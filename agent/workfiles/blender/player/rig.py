# the player: a traveler with a red hooded cape, boots and a satchel strap (kb/design.md),
# chibi proportions of the 16x32 sprite: a 10 px head with big messy hair, an 8 px caped
# body, short legs. units are art px, z up, facing -y; the character's left is +x.
# built and exported by agent/workfiles/blender/export.py, rasterized by `px raster`.

CELL = (16, 32)
GROUND = (8.0, 30.0)
TILT = 0.25


def mirror(p):
    return (-p[0], p[1], p[2])


BONES = [
    ("root", None, (0, 0, 0), (0, 0, 1)),
    ("pivot", "root", (0, 0, 4.6), (0, 0, 5.6)),
    ("hips", "pivot", (0, 0, 2.6), (0, 0, 4.0)),
    ("spine", "hips", (0, 0, 4.0), (0, 0, 9.4)),
    ("neck", "spine", (0, 0, 9.4), (0, 0, 10.4)),
    ("head", "neck", (0, 0, 10.4), (0, 0, 16.0)),
    ("cape", "spine", (0, 0.8, 9.4), (0, 1.4, 5.6)),
    ("cape_low", "cape", (0, 1.4, 5.6), (0, 1.8, 2.4)),
]
for side, sx in (("L", 1), ("R", -1)):
    BONES += [
        (f"thigh.{side}", "hips", (1.5 * sx, 0, 2.6), (1.5 * sx, 0, 1.3)),
        (f"shin.{side}", f"thigh.{side}", (1.5 * sx, 0, 1.3), (1.5 * sx, 0, 0.45)),
        (f"foot.{side}", f"shin.{side}", (1.5 * sx, 0, 0.45), (1.5 * sx, -1.2, 0.45)),
        (f"upperarm.{side}", "spine", (3.9 * sx, 0, 8.6), (4.3 * sx, 0, 6.6)),
        (f"forearm.{side}", f"upperarm.{side}", (4.3 * sx, 0, 6.6), (4.4 * sx, -0.3, 4.9)),
        (f"hand.{side}", f"forearm.{side}", (4.4 * sx, -0.3, 4.9), (4.4 * sx, -0.5, 4.2)),
    ]
BONES.append(("blade", "hand.R", (-4.4, -0.5, 4.4), (-4.4, -4.5, 4.4)))
# the off hand's blade (Shears): marked as hand_l for the second blade's grips
BONES.append(("blade.L", "hand.L", (4.4, -0.5, 4.4), (4.4, -4.5, 4.4)))

PARTS = []


HAIR = (0, 0.8, 15.4)
CAPE = (0, 2.6, 6.4)
BODY = (0, -0.6, 6.0)


def part(name, bone, shape, size, at, mat, rot=(0, 0, 0), shade=None):
    PARTS.append((name, bone, shape, size, at, rot, mat, shade))


def pair(name, bone, shape, size, at, mat, rot=(0, 0, 0), shade=None):
    sided = any(b[0] == f"{bone}.L" for b in BONES)
    left, right = (f"{bone}.L", f"{bone}.R") if sided else (bone, bone)
    flipped = None if shade is None else mirror(shade)
    part(f"{name}.L", left, shape, size, at, mat, rot, shade)
    part(f"{name}.R", right, shape, size, mirror(at), mat, (rot[0], -rot[1], -rot[2]), flipped)


pair("leg", "shin", "cylinder", (0.95, 0.95, 1.0), (1.5, 0, 1.5), "trousers")
pair("boot", "foot", "sphere", (1.15, 1.55, 0.8), (1.5, -0.45, 0.65), "boots")
part("torso", "spine", "sphere", (3.1, 2.2, 3.5), (0, 0, 6.3), "tunic", shade=BODY)
part("belt", "spine", "cylinder", (3.2, 2.2, 0.35), (0, 0, 4.2), "strap")
part("strap", "spine", "box", (0.45, 0.35, 3.6), (0.3, -2.15, 6.5), "strap", (0, 38, 0))
part("satchel", "hips", "box", (1.3, 1.0, 1.1), (3.5, -0.9, 3.6), "strap")
pair("upperarm", "upperarm", "sphere", (0.95, 0.95, 1.4), (3.8, 0, 7.6), "tunic", shade=BODY)
pair("forearm", "forearm", "sphere", (0.85, 0.85, 1.2), (4.0, -0.15, 5.8), "tunic", shade=BODY)
pair("hand", "hand", "sphere", (0.85, 0.85, 0.85), (4.1, -0.45, 4.4), "skin")
part("cape_back", "cape", "halfcone", (6.6, 3.0, 3.4), (0, 0.4, 6.2), "cape", shade=CAPE)
part("cape_hem", "cape_low", "halfcone", (6.9, 3.2, 1.2), (0, 0.6, 2.7), "cape", shade=CAPE)
part("mantle", "spine", "sphere", (4.5, 2.4, 1.4), (0, 0.8, 9.3), "cape", shade=CAPE)
part("hood", "neck", "sphere", (3.6, 2.0, 1.7), (0, 2.4, 10.5), "cape", shade=CAPE)

WELD = {n: "cape" for n in ("cape_back", "cape_hem", "mantle", "hood")}
part("head", "head", "sphere", (4.5, 4.1, 4.3), (0, 0, 14.4), "skin")
part("hair", "head", "sphere", (4.9, 4.4, 2.9), (0, 0.7, 17.5), "hair", shade=HAIR)
part("hair_back", "head", "sphere", (4.7, 2.6, 4.2), (0, 2.2, 14.8), "hair", shade=HAIR)
pair("sideburn", "head", "sphere", (0.7, 1.1, 1.8), (4.2, -0.4, 14.6), "hair", shade=HAIR)
SPIKES = [
    (-3.0, -3.3, 16.3, 160, -35, 1.1, 1.6),
    (-0.8, -3.9, 16.1, 172, 10, 1.2, 1.7),
    (1.6, -3.6, 16.2, 165, 30, 1.1, 1.6),
    (3.5, -2.4, 16.8, 150, 55, 1.0, 1.5),
    (-4.6, 0.2, 17.6, 0, -80, 1.3, 2.0),
    (-3.3, -0.6, 19.6, -10, -45, 1.3, 2.0),
    (-0.6, -0.4, 20.6, -15, -8, 1.4, 2.1),
    (2.2, 0.0, 20.2, -8, 30, 1.3, 2.0),
    (4.7, 0.6, 17.8, 10, 80, 1.3, 1.9),
    (-2.4, 3.0, 18.4, 60, -30, 1.3, 1.9),
    (1.6, 3.4, 17.8, 70, 25, 1.3, 1.9),
    (0.0, 3.8, 15.2, 95, 0, 1.2, 1.6),
]
for i, (x, y, z, rx, ry, r, ln) in enumerate(SPIKES):
    part(f"spike{i}", "head", "cone", (r, r, ln), (x, y, z), "hair", (rx, ry, 0), HAIR)
pair("eye_white", "head", "sphere", (0.55, 0.3, 0.9), (2.2, -3.85, 13.6), "eye_white")
pair("pupil", "head", "sphere", (0.5, 0.3, 0.9), (1.25, -4.15, 13.6), "pupil")
pair("lid", "head", "box", (1.0, 0.3, 0.25), (1.6, -4.25, 13.4), "pupil")

EYES_OPEN = ["lid.L", "lid.R"]
EYES_SHUT = ["eye_white.L", "eye_white.R", "pupil.L", "pupil.R"]

REST = {
    b: (0, 0, 0) for b, *_ in BONES
}
REST["root"] = ("loc", 0, 0, 0)


def pose(**bones):
    p = dict(REST)
    for k, v in bones.items():
        p[k.replace("_L", ".L").replace("_R", ".R")] = v
    return p


IDLE = 0
WALK = 1000
SWING = 3000
HURT = 4000
MORPH = 5000
BACK = 7000
CHOP = 8000
THRUST = 9000
SWING_DOWN = 10000
SWING_UP = 11000
BACK_DOWN = 12000
BACK_UP = 13000
THRUST_DOWN = 14000
THRUST_UP = 15000
RUN = 16000
SWEEP = 17000
SWEEP_DOWN = 18000
SWEEP_UP = 19000
STAB = 20000
STAB_DOWN = 21000
STAB_UP = 22000
LIFT = 23000
CARRY = 24000
THROW = 25000

walk_cycle = 48
step = walk_cycle // 2
run_frame = 5


def walk_pose(t, lead):
    other = "R" if lead == "L" else "L"
    phases = [
        dict(fwd=-28, back=24, knee=8, bob=0.0, arm=26, cape=-4),
        dict(fwd=-12, back=12, knee=30, bob=-0.6, arm=14, cape=4),
        dict(fwd=6, back=-8, knee=40, bob=0.5, arm=-4, cape=8),
    ][t]
    return pose(
        root=("loc", 0, 0, phases["bob"]),
        spine=(4, 0, 0),
        **{
            f"thigh_{lead}": (phases["fwd"], 0, 0),
            f"shin_{lead}": (6, 0, 0),
            f"thigh_{other}": (phases["back"], 0, 0),
            f"shin_{other}": (phases["knee"], 0, 0),
            f"upperarm_{lead}": (phases["arm"], 0, 0),
            f"upperarm_{other}": (-phases["arm"], 0, 0),
            f"forearm_{lead}": (-10, 0, 0),
            f"forearm_{other}": (-18, 0, 0),
        },
        cape=(phases["cape"], 0, 0),
        cape_low=(phases["cape"] * 0.6, 0, 0),
    )


def run_pose(t, lead):
    other = "R" if lead == "L" else "L"
    p = [
        dict(stance=(-4, 24), free=(40, 100), bob=-1.0, arm=12, lean=14, cape=30, low=14),
        dict(stance=(30, 16), free=(-64, 74), bob=0.0, arm=-50, lean=16, cape=26, low=10),
        dict(stance=(50, 70), free=(-50, 20), bob=1.5, arm=-60, lean=12, cape=20, low=6),
    ][t]
    spread = 10 if lead == "L" else -10
    return pose(
        root=("loc", 0, 0, p["bob"]),
        spine=(p["lean"], 0, 0),
        **{
            f"thigh_{lead}": (p["stance"][0], 0, 0),
            f"shin_{lead}": (p["stance"][1], 0, 0),
            f"thigh_{other}": (p["free"][0], 0, 0),
            f"shin_{other}": (p["free"][1], 0, 0),
            f"upperarm_{lead}": (p["arm"], 0, -spread),
            f"upperarm_{other}": (-p["arm"], 0, spread),
            f"forearm_{lead}": (-100, 0, 0),
            f"forearm_{other}": (-100, 0, 0),
        },
        cape=(p["cape"], 0, 0),
        cape_low=(p["low"], 0, 0),
    )


HIGH = dict(spine=(-6, -20, 4), upperarm_R=(10, 0, 140), forearm_R=(30, 0, 0))
LOW = dict(spine=(16, 50, -14), upperarm_R=(-60, 0, -60))


def keyed(at, frames, blades=None, off_blades=None):
    blades = blades or [None] * len(frames)
    off_blades = off_blades or [None] * len(frames)
    return [(at + 10 * i, pose(**f, **({"blade": b} if b else {}),
                              **({"blade_L": o} if o else {})))
            for i, (f, b, o) in enumerate(zip(frames, blades, off_blades))]


def front_swing(at, mid):
    return keyed(at, [
        dict(HIGH, root=("loc", 0, 0, -0.6), upperarm_L=(20, 0, -10), thigh_R=(16, 0, 0),
             thigh_L=(-14, 0, 0), shin_L=(20, 0, 0), cape=(-6, 12, 0)),
        dict(mid, root=("loc", 0, 0, -0.3), upperarm_L=(30, 0, -20), thigh_R=(-34, 0, 0),
             thigh_L=(26, 0, 0), shin_L=(18, 0, 0), cape=(14, -12, 0), cape_low=(10, 0, 0)),
        dict(LOW, spine=(16, 50, 2), root=("loc", 0, 0, -0.5), upperarm_L=(36, 0, -20),
             thigh_R=(-30, 0, 0), thigh_L=(24, 0, 0), shin_L=(16, 0, 0), cape=(18, -16, 0),
             cape_low=(14, 0, 0)),
        dict(spine=(6, 16, 0), upperarm_R=(-30, 0, -20), forearm_R=(-30, 0, 0),
             thigh_R=(-10, 0, 0), thigh_L=(8, 0, 0), cape=(6, 0, 0)),
    ])


def front_back(at, mid, blades):
    return keyed(at, [
        dict(LOW, root=("loc", 0.5, 0, -0.5), upperarm_L=(10, 0, -10), thigh_L=(-16, 0, 0),
             thigh_R=(14, 0, 0), cape=(4, -14, 0)),
        dict(mid, root=("loc", 0, 0, 0.3), upperarm_L=(30, 0, -20), thigh_L=(14, 0, 0),
             thigh_R=(-24, 0, 0), cape=(-10, 14, 0), cape_low=(-8, 0, 0)),
        dict(HIGH, root=("loc", 0, 0, 0.2), upperarm_L=(36, 0, -20), thigh_L=(12, 0, 0),
             thigh_R=(-20, 0, 0), cape=(-14, 18, 0), cape_low=(-10, 0, 0)),
        dict(spine=(2, -10, 0), upperarm_R=(-40, 0, 20), forearm_R=(-30, 0, 0),
             thigh_R=(-8, 0, 0), cape=(-4, 6, 0)),
    ], blades)


def front_thrust(at, back, stab, pull, blades):
    return keyed(at, [
        dict(back, root=("loc", -0.4, 0, -0.4), spine=(-4, -24, 0), upperarm_L=(-60, 0, -20),
             forearm_L=(-20, 0, 0), thigh_L=(-16, 0, 0), thigh_R=(16, 0, 0), cape=(-4, 10, 0)),
        dict(stab, root=("loc", 0, 0, -1.0), upperarm_L=(30, 0, -20), thigh_R=(-46, 0, 0),
             shin_R=(10, 0, 0), thigh_L=(34, 0, 0), shin_L=(24, 0, 0), cape=(20, -10, 0),
             cape_low=(16, 0, 0)),
        dict(pull, root=("loc", 0, 0, -0.7), upperarm_L=(10, 0, -20), thigh_R=(-30, 0, 0),
             shin_R=(10, 0, 0), thigh_L=(22, 0, 0), shin_L=(18, 0, 0), cape=(10, -4, 0),
             cape_low=(8, 0, 0)),
        dict(spine=(4, 4, 0), upperarm_R=(-20, 0, 0), forearm_R=(-40, 0, 0),
             thigh_R=(-10, 0, 0), cape=(6, 0, 0)),
    ], blades)


def lunge(at, yaw, guard, out, pull):
    return keyed(at, [
        dict(guard, root=("loc", 0, 2.5, -1.0), spine=(-4, yaw, 0), upperarm_L=(-160, 0, -40),
             forearm_L=(-60, 0, 0), thigh_R=(-30, 0, 0), shin_R=(30, 0, 0),
             thigh_L=(24, 0, 0), shin_L=(20, 0, 0), cape=(-6, -0.6 * yaw, 0)),
        dict(out, root=("loc", 0, -4.0, -2.4), spine=(16, yaw + 10, 0), upperarm_L=(40, 0, -30),
             forearm_L=(-10, 0, 0), thigh_R=(-70, 0, 0), shin_R=(50, 0, 0), thigh_L=(55, 0, 0),
             cape=(24, -0.6 * yaw, 0), cape_low=(16, 0, 0)),
        dict(pull, root=("loc", 0, -1.5, -1.2), spine=(8, yaw + 5, 0), upperarm_L=(30, 0, -60),
             forearm_L=(-30, 0, 0), thigh_R=(-50, 0, 0), shin_R=(36, 0, 0), thigh_L=(36, 0, 0),
             shin_L=(8, 0, 0), cape=(12, -0.5 * yaw, 0), cape_low=(8, 0, 0)),
        dict(spine=(4, 0.4 * yaw, 0), upperarm_R=(-40, 0, 0), forearm_R=(-40, 0, 0),
             thigh_R=(-12, 0, 0), thigh_L=(8, 0, 0), cape=(6, -8, 0)),
    ])


ACTIONS = {
    "idle": [
        (IDLE, pose()),
        (IDLE + 40, pose(root=("loc", 0, 0, -0.55), spine=(3, 0, 0), cape=(3, 0, 0))),
        (IDLE + 80, pose()),
    ],
    "walk": [
        (WALK, walk_pose(0, "L")),
        (WALK + 8, walk_pose(1, "L")),
        (WALK + 16, walk_pose(2, "L")),
        (WALK + 24, walk_pose(0, "R")),
        (WALK + 32, walk_pose(1, "R")),
        (WALK + 40, walk_pose(2, "R")),
        (WALK + 48, walk_pose(0, "L")),
    ],
    "run": [(RUN + run_frame * i, run_pose(i % 3, "L" if i % 6 < 3 else "R"))
            for i in range(7)],
    "swing": [
        (SWING, pose(root=("loc", 0, 0, -0.6), spine=(-6, -16, 8), head=(-4, 10, 0),
                     upperarm_R=(-150, 0, 30), forearm_R=(-40, 0, 0), blade=(60, 0, 0),
                     upperarm_L=(20, 0, -10), thigh_R=(16, 0, 0), thigh_L=(-14, 0, 0),
                     shin_L=(20, 0, 0), cape=(-6, 12, 0))),
        (SWING + 10, pose(root=("loc", 0, 0, -0.3), spine=(16, 16, -4), head=(6, -10, 0),
                          upperarm_R=(-85, 0, -30), forearm_R=(-10, 0, 0), blade=(0, 0, 0),
                          upperarm_L=(30, 0, -20), thigh_R=(-34, 0, 0), thigh_L=(26, 0, 0),
                          shin_L=(18, 0, 0), cape=(14, -12, 0), cape_low=(10, 0, 0))),
        (SWING + 20, pose(root=("loc", 0, 0, -0.5), spine=(18, 20, -6), head=(8, -14, 0),
                          upperarm_R=(-40, 0, -50), forearm_R=(-30, 0, 0), blade=(-20, 0, 0),
                          upperarm_L=(36, 0, -20), thigh_R=(-30, 0, 0), thigh_L=(24, 0, 0),
                          shin_L=(16, 0, 0), cape=(18, -16, 0), cape_low=(14, 0, 0))),
        (SWING + 30, pose(spine=(6, 12, 0), upperarm_R=(-30, 0, -10), forearm_R=(-30, 0, 0),
                          thigh_R=(-10, 0, 0), thigh_L=(8, 0, 0), cape=(6, 0, 0))),
    ],
    "back": [
        (BACK, pose(root=("loc", 0, 0, -0.5), spine=(6, 24, -6), head=(0, -10, 0),
                    upperarm_R=(-50, 0, -60), forearm_R=(-60, 0, 0), blade=(156, 30, 0),
                    upperarm_L=(10, 0, -10), thigh_L=(-16, 0, 0), thigh_R=(14, 0, 0),
                    cape=(4, -14, 0))),
        (BACK + 10, pose(root=("loc", 0, 0, 0.3), spine=(4, -22, 6), head=(-4, 12, 0),
                         upperarm_R=(-115, 0, 40), forearm_R=(-10, 0, 0), blade=(-68, 0, 0),
                         upperarm_L=(30, 0, -20), thigh_L=(14, 0, 0), thigh_R=(-24, 0, 0),
                         cape=(-10, 14, 0), cape_low=(-8, 0, 0))),
        (BACK + 20, pose(root=("loc", 0, 0, 0.2), spine=(-2, -30, 8), head=(-6, 16, 0),
                         upperarm_R=(-150, 0, 50), forearm_R=(-10, 0, 0), blade=(-49, 0, 0),
                         upperarm_L=(36, 0, -20), thigh_L=(12, 0, 0), thigh_R=(-20, 0, 0),
                         cape=(-14, 18, 0), cape_low=(-10, 0, 0))),
        (BACK + 30, pose(spine=(2, -10, 0), upperarm_R=(-40, 0, 20), forearm_R=(-30, 0, 0),
                         thigh_R=(-8, 0, 0), cape=(-4, 6, 0))),
    ],
    "chop": [
        (CHOP, pose(root=("loc", 0, 0, 0.3), spine=(-14, 0, 0), head=(-10, 0, 0),
                    upperarm_R=(-175, 0, 6), forearm_R=(-30, 0, 0), blade=(-102, 0, 0),
                    upperarm_L=(-150, 0, -6), forearm_L=(-40, 0, 0), thigh_R=(10, 0, 0),
                    thigh_L=(-10, 0, 0), cape=(-12, 0, 0), cape_low=(-8, 0, 0))),
        (CHOP + 10, pose(root=("loc", 0, 0, -0.8), spine=(22, 0, 0), head=(10, 0, 0),
                         upperarm_R=(-80, 0, -6), forearm_R=(-6, 0, 0), blade=(-80, 0, 0),
                         upperarm_L=(-70, 0, 6), forearm_L=(-10, 0, 0), thigh_R=(-36, 0, 0),
                         thigh_L=(28, 0, 0), shin_L=(24, 0, 0), cape=(18, 0, 0),
                         cape_low=(16, 0, 0))),
        (CHOP + 20, pose(root=("loc", 0, 0, -1.0), spine=(30, 0, 0), head=(14, 0, 0),
                         upperarm_R=(-36, 0, -6), forearm_R=(-10, 0, 0), blade=(-91, 0, 0),
                         upperarm_L=(-30, 0, 6), forearm_L=(-10, 0, 0), thigh_R=(-34, 0, 0),
                         thigh_L=(26, 0, 0), shin_L=(30, 0, 0), cape=(22, 0, 0),
                         cape_low=(18, 0, 0))),
        (CHOP + 30, pose(spine=(8, 0, 0), upperarm_R=(-30, 0, 0), forearm_R=(-30, 0, 0),
                         thigh_R=(-10, 0, 0), thigh_L=(8, 0, 0), cape=(6, 0, 0))),
    ],
    "thrust": [
        (THRUST, pose(root=("loc", 0, 0, -0.4), spine=(-4, -24, 0), head=(0, 14, 0),
                      upperarm_R=(45, 0, 10), forearm_R=(-100, 0, 0), blade=(-57, 0, 0),
                      upperarm_L=(-60, 0, -20), forearm_L=(-20, 0, 0), thigh_L=(-16, 0, 0),
                      thigh_R=(16, 0, 0), cape=(-4, 10, 0))),
        (THRUST + 10, pose(root=("loc", 0, 0, -1.0), spine=(18, 18, 0), head=(4, -10, 0),
                           upperarm_R=(-88, 0, -4), forearm_R=(0, 0, 0), blade=(-78, 0, 0),
                           upperarm_L=(30, 0, -20), thigh_R=(-46, 0, 0), shin_R=(10, 0, 0),
                           thigh_L=(34, 0, 0), shin_L=(24, 0, 0), cape=(20, -10, 0),
                           cape_low=(16, 0, 0))),
        (THRUST + 20, pose(root=("loc", 0, 0, -0.7), spine=(10, 8, 0), head=(2, -4, 0),
                           upperarm_R=(15, 0, 4), forearm_R=(-95, 0, 0), blade=(-73, 0, 0),
                           upperarm_L=(10, 0, -20), thigh_R=(-30, 0, 0), shin_R=(10, 0, 0),
                           thigh_L=(22, 0, 0), shin_L=(18, 0, 0), cape=(10, -4, 0),
                           cape_low=(8, 0, 0))),
        (THRUST + 30, pose(spine=(4, 4, 0), upperarm_R=(-20, 0, 0), forearm_R=(-40, 0, 0),
                           thigh_R=(-10, 0, 0), cape=(6, 0, 0))),
    ],
    "swing_down": front_swing(SWING_DOWN, dict(spine=(12, 14, 0), upperarm_R=(-50, 0, 10),
                                               forearm_R=(-10, 0, 0))),
    "swing_up": front_swing(SWING_UP, dict(spine=(8, 20, 0), upperarm_R=(-150, 0, -30),
                                           forearm_R=(-10, 0, 0))),
    "back_down": front_back(BACK_DOWN, dict(spine=(4, 10, 0), upperarm_R=(-100, 0, 10),
                                            forearm_R=(-10, 0, 0)),
                            [(-102, 0, 144), (-174, 0, -174), (-48, 0, 30), (36, 0, 6)]),
    "back_up": front_back(BACK_UP, dict(spine=(4, 10, 0), upperarm_R=(-140, 0, 0),
                                        forearm_R=(-10, 0, 0)),
                          [(-78, 0, -138), (-60, 0, -36), (-144, 0, -150), (168, 0, -180)]),
    "thrust_down": front_thrust(THRUST_DOWN,
                                dict(upperarm_R=(-50, 0, 40), forearm_R=(-110, 0, 0)),
                                dict(spine=(10, 18, 0), upperarm_R=(-84, 0, -20)),
                                dict(spine=(6, 10, 0), upperarm_R=(-45, 0, 20),
                                     forearm_R=(-80, 0, 0)),
                                [(-6, 0, 150), (-174, 0, 15), (-174, 0, 0), (48, 0, 12)]),
    "thrust_up": front_thrust(THRUST_UP, dict(upperarm_R=(30, 0, 30), forearm_R=(-60, 0, 0)),
                              dict(spine=(14, 0, 0), upperarm_R=(-160, 0, -30)),
                              dict(spine=(8, 0, 0), upperarm_R=(-80, 0, -20),
                                   forearm_R=(-60, 0, 0)),
                              [(168, 0, 138), (-115, -42, 150), (-93, 0, 150), (18, 0, 6)]),
    "sweep": [
        (SWEEP, pose(root=("loc", 0, 0.8, -1.2), spine=(12, -35, 4), head=(0, 20, 0),
                     upperarm_R=(50, 0, 60), forearm_R=(-10, 0, 0), blade=(0, 0, -150),
                     upperarm_L=(-60, 0, -20), forearm_L=(-30, 0, 0), thigh_R=(30, 0, 0),
                     shin_R=(20, 0, 0), thigh_L=(-26, 0, 0), shin_L=(30, 0, 0),
                     cape=(-4, 25, 0))),
        (SWEEP + 10, pose(root=("loc", 0, -1.0, -1.4), spine=(18, 30, -4), head=(4, -15, 0),
                          upperarm_R=(-85, 0, 20), forearm_R=(0, 0, 0), blade=(0, 0, -80),
                          upperarm_L=(30, 0, -10), thigh_L=(-50, 0, 0), shin_L=(30, 0, 0),
                          thigh_R=(40, 0, 0), shin_R=(16, 0, 0), cape=(16, -20, 0),
                          cape_low=(12, 0, 0))),
        (SWEEP + 20, pose(root=("loc", 0.4, -1.0, -1.2), spine=(18, 50, -8), head=(6, -25, 0),
                          upperarm_R=(-70, 0, -60), forearm_R=(-20, 0, 0), blade=(0, 0, -40),
                          upperarm_L=(30, 0, -10), thigh_L=(-50, 0, 0), shin_L=(30, 0, 0),
                          thigh_R=(40, 0, 0), shin_R=(16, 0, 0), cape=(20, -30, 0),
                          cape_low=(14, 0, 0))),
        (SWEEP + 30, pose(spine=(6, 20, 0), upperarm_R=(-30, 0, -20), forearm_R=(-30, 0, 0),
                          thigh_L=(-12, 0, 0), thigh_R=(8, 0, 0), cape=(6, -6, 0))),
    ],
    "stab": lunge(STAB, 40, dict(upperarm_R=(40, 0, 0), forearm_R=(-120, 0, 0)),
                  dict(upperarm_R=(-90, 0, 0)),
                  dict(upperarm_R=(-80, 0, 0), forearm_R=(-40, 0, 0))),
    "stab_down": lunge(STAB_DOWN, 20, dict(upperarm_R=(30, 0, 20), forearm_R=(-110, 0, 0)),
                       dict(upperarm_R=(-80, 0, 10)),
                       dict(upperarm_R=(-70, 0, 10), forearm_R=(-40, 0, 0))),
    "stab_up": lunge(STAB_UP, 10, dict(upperarm_R=(30, 0, 30), forearm_R=(-110, 0, 0)),
                     dict(upperarm_R=(-100, 0, 30)),
                     dict(upperarm_R=(-80, 0, 30), forearm_R=(-40, 0, 0))),
    "hunch": [
        (MORPH, pose()),
        (MORPH + 10, pose(root=("loc", 0, 0, -0.8), spine=(28, 0, 0), neck=(-14, 0, 0),
                          upperarm_L=(-30, 0, -40), upperarm_R=(-30, 0, 40),
                          forearm_L=(-50, 0, 0), forearm_R=(-50, 0, 0), thigh_L=(-24, 0, 0),
                          thigh_R=(-24, 0, 0), shin_L=(36, 0, 0), shin_R=(36, 0, 0),
                          cape=(-24, 0, 0), cape_low=(-20, 0, 0))),
    ],
    "hurt": [
        (HURT, pose(root=("loc", 0, 0, -0.3), spine=(-12, 0, 0), neck=(-10, 0, 0),
                    head=(-14, 0, 0), upperarm_L=(-30, 0, -25), upperarm_R=(-30, 0, 25),
                    forearm_L=(-30, 0, 0), forearm_R=(-30, 0, 0), cape=(-14, 0, 0))),
    ],
}

HOLD = dict(spine=(-2, 0, 0), neck=(2, 0, 0), upperarm_L=(-34, 0, 22),
            upperarm_R=(-34, 0, -22), forearm_L=(-74, 0, 0), forearm_R=(-74, 0, 0))


LOADED_BOB = 1.8


def holding(p):
    _, x, y, bob = p["root"]
    return {**p, **pose(**HOLD, root=("loc", x, y, bob * LOADED_BOB), cape=p["cape"])}


ACTIONS["lift"] = [
    (LIFT, pose(root=("loc", 0, 0, -2.0), spine=(24, 0, 0), neck=(-14, 0, 0),
                upperarm_L=(-44, 0, 12), upperarm_R=(-44, 0, -12), forearm_L=(-20, 0, 0),
                forearm_R=(-20, 0, 0), thigh_L=(-54, 0, 0), thigh_R=(-42, 0, 0),
                shin_L=(76, 0, 0), shin_R=(72, 0, 0), cape=(-18, 0, 0),
                cape_low=(-12, 0, 0))),
    (LIFT + 10, pose(root=("loc", 0, 0, 0.1), **HOLD, cape=(2, 0, 0))),
]
ACTIONS["carry"] = [(CARRY + t - WALK, holding(p)) for t, p in ACTIONS["walk"]]
ACTIONS["throw"] = [
    (THROW, pose(root=("loc", 0, 0.3, 0.1), spine=(-10, 0, 0), neck=(8, 0, 0),
                 upperarm_L=(-100, 0, 10), upperarm_R=(-100, 0, -10), forearm_L=(-6, 0, 0),
                 forearm_R=(-6, 0, 0), thigh_L=(-14, 0, 0), shin_L=(6, 0, 0),
                 thigh_R=(12, 0, 0), shin_R=(16, 0, 0), cape=(6, 0, 0), cape_low=(4, 0, 0))),
    (THROW + 10, pose(root=("loc", 0, -0.4, -0.4), spine=(18, 0, 0), neck=(-6, 0, 0),
                      upperarm_L=(-72, 0, 8), upperarm_R=(-72, 0, -8),
                      forearm_L=(-10, 0, 0), forearm_R=(-10, 0, 0), thigh_L=(-26, 0, 0),
                      shin_L=(10, 0, 0), thigh_R=(16, 0, 0), shin_R=(24, 0, 0),
                      cape=(10, 0, 0), cape_low=(6, 0, 0))),
]

BACK_CUT = 26000
TURN = 27000
LONG_LUNGE = 28000
HELD = 29000

# the old three blades' branch moves (lane combat-old3): a backhand stepping away, a cut out of
# a spin (the turn frame first), the greatsword's long two handed lunge, the late chop's held
# coil before the chop's own frames
ACTIONS["back_cut"] = keyed(BACK_CUT, [
    dict(root=("loc", 0, 1.0, -0.4), spine=(-2, 30, -6), head=(2, -14, 0),
         upperarm_R=(-50, 0, -60), forearm_R=(-60, 0, 0), upperarm_L=(10, 0, -10),
         thigh_R=(-22, 0, 0), thigh_L=(20, 0, 0), shin_L=(16, 0, 0), cape=(-4, -14, 0)),
    dict(root=("loc", 0, 2.0, -0.7), spine=(-12, -22, 6), head=(4, 12, 0),
         upperarm_R=(-115, 0, 40), forearm_R=(-10, 0, 0), upperarm_L=(30, 0, -30),
         thigh_R=(-32, 0, 0), shin_R=(6, 0, 0), thigh_L=(34, 0, 0), shin_L=(30, 0, 0),
         cape=(-8, 12, 0), cape_low=(-2, 0, 0)),
    dict(root=("loc", 0, 2.6, -0.5), spine=(-16, -32, 8), head=(6, 16, 0),
         upperarm_R=(-150, 0, 50), forearm_R=(-10, 0, 0), upperarm_L=(36, 0, -30),
         thigh_R=(-34, 0, 0), shin_R=(4, 0, 0), thigh_L=(30, 0, 0), shin_L=(24, 0, 0),
         cape=(-10, 16, 0), cape_low=(-4, 0, 0)),
    dict(root=("loc", 0, 1.6, -0.1), spine=(-4, -10, 0), upperarm_R=(-40, 0, 20),
         forearm_R=(-30, 0, 0), thigh_R=(-12, 0, 0), thigh_L=(14, 0, 0), cape=(-8, 6, 0)),
], [(156, 30, 0), (-68, 0, 0), (-49, 0, 0), None])
SWEPT = [p for _, p in ACTIONS["sweep"]]
ACTIONS["turn"] = [
    (TURN, {**SWEPT[0], "pivot": (0, 80, 0), "cape": (-10, 50, 0), "cape_low": (-8, 0, 0)}),
    (TURN + 10, {**SWEPT[1], "pivot": (0, 25, 0), "cape": (10, 30, 0)}),
    (TURN + 20, {**SWEPT[2], "pivot": (0, 0, 0)}),
    (TURN + 30, {**SWEPT[2], "pivot": (0, -25, 0), "cape": (24, -45, 0), "cape_low": (16, 0, 0),
                 "upperarm.R": (-55, 0, -80), "blade": (0, 0, 0)}),
    (TURN + 40, {**SWEPT[3], "pivot": (0, -10, 0), "cape": (8, -16, 0)}),
]
ACTIONS["long_lunge"] = keyed(LONG_LUNGE, [
    dict(root=("loc", 0, 4.0, -1.8), spine=(-6, -30, 0), head=(0, 18, 0),
         upperarm_R=(45, 0, 10), forearm_R=(-100, 0, 0), upperarm_L=(30, 0, 30),
         forearm_L=(-90, 0, 0), thigh_R=(-30, 0, 0), shin_R=(30, 0, 0), thigh_L=(30, 0, 0),
         shin_L=(30, 0, 0), cape=(-4, 12, 0)),
    dict(root=("loc", 0, -3.5, -3.0), spine=(26, 10, 0), head=(-14, -6, 0),
         upperarm_R=(-88, 0, -4), forearm_R=(0, 0, 0), upperarm_L=(-80, 0, -30),
         forearm_L=(0, 0, 0), thigh_R=(-85, 0, 0), shin_R=(60, 0, 0), thigh_L=(70, 0, 0),
         cape=(32, -6, 0), cape_low=(22, 0, 0)),
    dict(root=("loc", 0, -3.0, -2.0), spine=(14, 6, 0), head=(-6, -4, 0),
         upperarm_R=(-40, 0, 0), forearm_R=(-50, 0, 0), upperarm_L=(-30, 0, -20),
         forearm_L=(-50, 0, 0), thigh_R=(-60, 0, 0), shin_R=(44, 0, 0), thigh_L=(46, 0, 0),
         shin_L=(10, 0, 0), cape=(16, 0, 0), cape_low=(10, 0, 0)),
    dict(root=("loc", 0, -1.0, -0.3), spine=(4, 0, 0), upperarm_R=(-30, 0, 0),
         forearm_R=(-40, 0, 0), thigh_R=(-14, 0, 0), thigh_L=(10, 0, 0), cape=(6, 0, 0)),
], [(-57, 0, 0), (-78, 0, 0), (-73, 0, 0), None])
CHOPPED = ACTIONS["chop"]
ACTIONS["held"] = [
    (HELD, pose(root=("loc", 0, 0.4, 0.6), spine=(-24, 0, 0), head=(-4, 0, 0),
                upperarm_R=(-158, 0, 6), forearm_R=(-30, 0, 0), blade=(-104, 0, 0),
                upperarm_L=(-140, 0, -6), forearm_L=(-40, 0, 0), thigh_R=(-20, 0, 0),
                shin_R=(30, 0, 0), thigh_L=(6, 0, 0), cape=(-16, 0, 0), cape_low=(-12, 0, 0))),
] + [(HELD + 10 * (i + 1), p) for i, (_, p) in enumerate(CHOPPED[1:])]
CLEAVE = 30000
BROAD = 31000

# the moon sword's own heavies (Chrono Trigger Frog's Weapons studied): the cleave hops with
# the stone high behind in both hands, legs tucked (the wind up, held long), slams down crouched with the blade
# planted (slash and contact), stays low, straightens; the broad sweep twists far back, drags the stone across on
# a wide low stance and ends wound the other way
ACTIONS["cleave"] = keyed(CLEAVE, [
    dict(root=("loc", 0, 0.8, 4.2), spine=(-24, 0, 0), head=(-10, 0, 0),
         upperarm_R=(-195, 0, 8), forearm_R=(-60, 0, 0), upperarm_L=(-185, 0, -8),
         forearm_L=(-64, 0, 0), thigh_R=(-64, 0, 0), shin_R=(90, 0, 0), thigh_L=(-44, 0, 0),
         shin_L=(80, 0, 0), cape=(-34, 0, 0), cape_low=(-24, 0, 0)),
    dict(root=("loc", 0, -1.4, -3.4), spine=(42, 0, 0), head=(16, 0, 0),
         upperarm_R=(-30, 0, -6), forearm_R=(-4, 0, 0), upperarm_L=(-24, 0, 6),
         forearm_L=(-6, 0, 0), thigh_R=(-62, 0, 0), shin_R=(50, 0, 0), thigh_L=(48, 0, 0),
         shin_L=(56, 0, 0), cape=(40, 0, 0), cape_low=(30, 0, 0)),
    dict(root=("loc", 0, -1.4, -3.0), spine=(38, 0, 0), head=(14, 0, 0),
         upperarm_R=(-24, 0, -6), forearm_R=(-10, 0, 0), upperarm_L=(-20, 0, 6),
         forearm_L=(-12, 0, 0), thigh_R=(-46, 0, 0), shin_R=(34, 0, 0), thigh_L=(34, 0, 0),
         shin_L=(44, 0, 0), cape=(24, 0, 0), cape_low=(18, 0, 0)),
    dict(root=("loc", 0, -0.6, -0.6), spine=(14, 0, 0), upperarm_R=(-30, 0, 0),
         forearm_R=(-40, 0, 0), upperarm_L=(-22, 0, 0), forearm_L=(-40, 0, 0),
         thigh_R=(-18, 0, 0), thigh_L=(12, 0, 0), cape=(10, 0, 0), cape_low=(6, 0, 0)),
], [(-112, 0, 0), (-92, 0, 0), (-96, 0, 0), None])
ACTIONS["broad_sweep"] = keyed(BROAD, [
    dict(root=("loc", 0, 1.2, -3.0), spine=(18, -78, 8), head=(0, 40, 0),
         upperarm_R=(50, 0, 72), forearm_R=(-14, 0, 0), upperarm_L=(-70, 0, -30),
         forearm_L=(-30, 0, 0), thigh_R=(38, 0, 0), shin_R=(24, 0, 0), thigh_L=(-34, 0, 0),
         shin_L=(34, 0, 0), cape=(-6, 36, 0), cape_low=(-4, 0, 0)),
    dict(root=("loc", 0, -1.4, -3.4), spine=(26, 15, -4), head=(4, -10, 0),
         upperarm_R=(-85, 0, 26), forearm_R=(0, 0, 0), upperarm_L=(36, 0, -14),
         thigh_L=(-74, 0, 0), shin_L=(40, 0, 0), thigh_R=(62, 0, 0), shin_R=(22, 0, 0),
         cape=(18, -10, 0), cape_low=(14, 0, 0)),
    dict(root=("loc", 0.5, -1.4, -3.2), spine=(26, 80, -10), head=(6, -40, 0),
         upperarm_R=(-74, 0, -66), forearm_R=(-20, 0, 0), upperarm_L=(36, 0, -14),
         thigh_L=(-74, 0, 0), shin_L=(40, 0, 0), thigh_R=(62, 0, 0), shin_R=(22, 0, 0),
         cape=(30, -54, 0), cape_low=(24, 0, 0)),
    dict(root=("loc", 0, -0.4, -0.5), spine=(8, 26, 0), upperarm_R=(-30, 0, -24),
         forearm_R=(-30, 0, 0), thigh_L=(-14, 0, 0), thigh_R=(10, 0, 0), cape=(8, -8, 0)),
], [(0, 0, -156), (0, 0, -80), (0, 0, -36), None])
REAP = 32000
BACK_REAP = 33000
HOOK = 34000
DASH = 35000
SPIN = 36000

# Fallow, the scythe (Chrono Trigger Macabre & Reaper, Magus's Weapons studied): both hands on
# the snath; the reap winds far back and drags the blade low and wide across the front, the
# back reap comes back out from across the body, the hook reaches high and pulls in, the dash
# coils and shoots forward with the blade trailing low, the spin turns the whole body round
# with the scythe held out. Knees bend so the feet stay on the floor (the moon heavies sank)
ACTIONS["reap"] = keyed(REAP, [
    dict(root=("loc", 0, 1.0, -1.0), spine=(16, -50, 4), head=(0, 30, 0),
         upperarm_R=(50, 0, 70), forearm_R=(-10, 0, 0), upperarm_L=(-40, 0, -10),
         forearm_L=(-40, 0, 0), thigh_R=(30, 0, 0), shin_R=(24, 0, 0), thigh_L=(-36, 0, 0),
         shin_L=(40, 0, 0), cape=(-4, 30, 0)),
    dict(root=("loc", 0, -0.8, -1.3), spine=(24, 25, -4), head=(4, -15, 0),
         upperarm_R=(-70, 0, 30), forearm_R=(0, 0, 0), upperarm_L=(20, 0, -20),
         forearm_L=(-20, 0, 0), thigh_L=(-50, 0, 0), shin_L=(44, 0, 0), thigh_R=(40, 0, 0),
         shin_R=(26, 0, 0), cape=(16, -20, 0), cape_low=(12, 0, 0)),
    dict(root=("loc", 0.4, -0.8, -1.2), spine=(22, 60, -8), head=(6, -30, 0),
         upperarm_R=(-60, 0, -70), forearm_R=(-20, 0, 0), upperarm_L=(30, 0, -10),
         thigh_L=(-48, 0, 0), shin_L=(42, 0, 0), thigh_R=(40, 0, 0), shin_R=(24, 0, 0),
         cape=(22, -36, 0), cape_low=(16, 0, 0)),
    dict(spine=(6, 20, 0), upperarm_R=(-30, 0, -20), forearm_R=(-30, 0, 0),
         thigh_L=(-12, 0, 0), thigh_R=(8, 0, 0), cape=(6, -6, 0)),
], [(0, 0, -160), (0, 0, -90), (0, 0, -30), None])
ACTIONS["back_reap"] = keyed(BACK_REAP, [
    dict(root=("loc", 0, -0.4, -1.0), spine=(16, 55, -6), head=(4, -25, 0),
         upperarm_R=(-60, 0, -70), forearm_R=(-30, 0, 0), upperarm_L=(20, 0, -10),
         thigh_L=(-40, 0, 0), shin_L=(36, 0, 0), thigh_R=(30, 0, 0), shin_R=(24, 0, 0),
         cape=(18, -30, 0), cape_low=(12, 0, 0)),
    dict(root=("loc", 0, 0.4, -1.3), spine=(22, -20, 4), head=(0, 10, 0),
         upperarm_R=(-80, 0, 40), forearm_R=(0, 0, 0), upperarm_L=(-20, 0, -20),
         thigh_R=(-44, 0, 0), shin_R=(42, 0, 0), thigh_L=(36, 0, 0), shin_L=(26, 0, 0),
         cape=(10, 20, 0)),
    dict(root=("loc", 0, 1.0, -1.2), spine=(18, -55, 6), head=(0, 30, 0),
         upperarm_R=(40, 0, 70), forearm_R=(-10, 0, 0), upperarm_L=(-50, 0, -20),
         forearm_L=(-30, 0, 0), thigh_R=(-40, 0, 0), shin_R=(38, 0, 0), thigh_L=(30, 0, 0),
         shin_L=(28, 0, 0), cape=(-6, 36, 0)),
    dict(spine=(4, -10, 0), upperarm_R=(-30, 0, 10), forearm_R=(-30, 0, 0),
         thigh_R=(-10, 0, 0), thigh_L=(8, 0, 0), cape=(4, 6, 0)),
], [(0, 0, -20), (0, 0, -100), (0, 0, -165), None])
ACTIONS["hook"] = keyed(HOOK, [
    dict(root=("loc", 0, 0.6, 0.2), spine=(-14, 0, 0), head=(-6, 0, 0),
         upperarm_R=(-170, 0, 10), forearm_R=(-20, 0, 0), upperarm_L=(-150, 0, -10),
         forearm_L=(-30, 0, 0), thigh_R=(-20, 0, 0), shin_R=(20, 0, 0), thigh_L=(14, 0, 0),
         cape=(-14, 0, 0), cape_low=(-10, 0, 0)),
    dict(root=("loc", 0, -1.2, -1.0), spine=(30, 0, 0), head=(10, 0, 0),
         upperarm_R=(-70, 0, 0), forearm_R=(0, 0, 0), upperarm_L=(-64, 0, 0),
         forearm_L=(-10, 0, 0), thigh_R=(-50, 0, 0), shin_R=(48, 0, 0), thigh_L=(40, 0, 0),
         shin_L=(30, 0, 0), cape=(24, 0, 0), cape_low=(16, 0, 0)),
    dict(root=("loc", 0, 0.8, -0.8), spine=(-10, 0, 0), head=(-4, 0, 0),
         upperarm_R=(-60, 0, 10), forearm_R=(-60, 0, 0), upperarm_L=(-50, 0, -10),
         forearm_L=(-60, 0, 0), thigh_R=(-10, 0, 0), shin_R=(30, 0, 0), thigh_L=(30, 0, 0),
         shin_L=(34, 0, 0), cape=(-10, 0, 0)),
    dict(spine=(4, 0, 0), upperarm_R=(-30, 0, 0), forearm_R=(-40, 0, 0),
         thigh_R=(-10, 0, 0), thigh_L=(8, 0, 0), cape=(4, 0, 0)),
], [(-102, 0, 0), (-84, 0, 0), (-96, 0, 0), None])
ACTIONS["dash"] = keyed(DASH, [
    dict(root=("loc", 0, 0.8, -1.2), spine=(26, -20, 0), head=(-10, 10, 0),
         upperarm_R=(40, 0, 20), forearm_R=(-20, 0, 0), upperarm_L=(30, 0, -10),
         forearm_L=(-30, 0, 0), thigh_R=(-60, 0, 0), shin_R=(70, 0, 0), thigh_L=(-20, 0, 0),
         shin_L=(60, 0, 0), cape=(-10, 10, 0)),
    dict(root=("loc", 0, -1.6, -1.0), spine=(36, -10, 0), head=(-20, 6, 0),
         upperarm_R=(60, 0, 10), forearm_R=(0, 0, 0), upperarm_L=(50, 0, -10),
         thigh_R=(-70, 0, 0), shin_R=(50, 0, 0), thigh_L=(50, 0, 0), shin_L=(16, 0, 0),
         cape=(40, 0, 0), cape_low=(30, 0, 0)),
    dict(root=("loc", 0, -1.6, -1.0), spine=(32, -6, 0), head=(-16, 4, 0),
         upperarm_R=(55, 0, 10), upperarm_L=(45, 0, -10), thigh_R=(-60, 0, 0),
         shin_R=(50, 0, 0), thigh_L=(46, 0, 0), shin_L=(18, 0, 0), cape=(46, 0, 0),
         cape_low=(36, 0, 0)),
    dict(root=("loc", 0, -0.6, -0.6), spine=(10, 0, 0), upperarm_R=(-20, 0, 0),
         forearm_R=(-30, 0, 0), thigh_R=(-20, 0, 0), shin_R=(26, 0, 0), thigh_L=(14, 0, 0),
         cape=(10, 0, 0)),
], [(80, 0, 0), (90, 0, 0), (88, 0, 0), None])
HELD_OUT = dict(root=("loc", 0, 0, -1.0), spine=(14, 0, 0), upperarm_R=(-80, 0, 40),
                forearm_R=(0, 0, 0), upperarm_L=(-70, 0, -20), forearm_L=(-10, 0, 0),
                thigh_R=(-36, 0, 0), shin_R=(36, 0, 0), thigh_L=(30, 0, 0), shin_L=(30, 0, 0))
# the spin is the held out pose seen from each facing in turn (one frame a shot, the strips
# put together by hand in turning order: right, down, left, up), each with its own head
ACTIONS["spin"] = keyed(SPIN, [dict(HELD_OUT, cape=(10, 0, 0))], [(-92, 0, 0)])
SHIV = 37000
SHIV_LOW = 38000
RIP_BACK = 39000
TWIST = 40000
DRAG = 41000
# Dreck, the knife: one hand, close in, small steps; the free hand up as a guard. The shiv
# jabs at the chest from the hip, the low shiv crouches and jabs at the belly, the rip comes
# backhand from across the chest and flings wide, the twist drives in with the off hand on
# the pommel and turns the wrist (its third frame is held while the knife sticks), the drag
# pulls the edge slowly across the whole body. Root drop at most 1.6 (the moon heavies sank)
DRECK_GUARD = dict(upperarm_L=(-70, 0, -24), forearm_L=(-70, 0, 0))
ACTIONS["shiv"] = keyed(SHIV, [
    dict(DRECK_GUARD, root=("loc", 0, 0, -0.6), spine=(-4, 20, 0), upperarm_R=(30, 0, 0),
         forearm_R=(-110, 0, 0), thigh_R=(-30, 0, 0), shin_R=(30, 0, 0), thigh_L=(16, 0, 0),
         shin_L=(14, 0, 0), cape=(-4, -10, 0)),
    dict(root=("loc", 0, -1.6, -1.0), spine=(12, 30, 0), head=(2, -10, 0),
         upperarm_R=(-95, 0, 0), forearm_R=(-5, 0, 0), upperarm_L=(10, 0, -30),
         forearm_L=(-40, 0, 0), thigh_R=(-40, 0, 0), shin_R=(36, 0, 0), thigh_L=(32, 0, 0),
         shin_L=(10, 0, 0), cape=(16, -16, 0), cape_low=(10, 0, 0)),
    dict(root=("loc", 0, -1.2, -0.9), spine=(10, 28, 0), head=(2, -10, 0),
         upperarm_R=(-85, 0, 0), forearm_R=(-30, 0, 0), upperarm_L=(0, 0, -30),
         forearm_L=(-50, 0, 0), thigh_R=(-36, 0, 0), shin_R=(32, 0, 0), thigh_L=(28, 0, 0),
         shin_L=(10, 0, 0), cape=(12, -12, 0), cape_low=(8, 0, 0)),
    dict(DRECK_GUARD, root=("loc", 0, -0.4, -0.4), spine=(4, 12, 0), upperarm_R=(-40, 0, 0),
         forearm_R=(-60, 0, 0), thigh_R=(-12, 0, 0), thigh_L=(8, 0, 0), cape=(6, -6, 0)),
])
ACTIONS["shiv_low"] = keyed(SHIV_LOW, [
    dict(DRECK_GUARD, root=("loc", 0, 0.6, -1.0), spine=(18, 20, 0), upperarm_R=(40, 0, 0),
         forearm_R=(-100, 0, 0), thigh_R=(-40, 0, 0), shin_R=(60, 0, 0), thigh_L=(20, 0, 0),
         shin_L=(40, 0, 0), cape=(-6, -10, 0)),
    dict(root=("loc", 0, -1.8, -1.1), spine=(28, 30, 0), head=(-8, -10, 0),
         upperarm_R=(-55, 0, 0), forearm_R=(0, 0, 0), upperarm_L=(10, 0, -30),
         forearm_L=(-50, 0, 0), thigh_R=(-62, 0, 0), shin_R=(56, 0, 0), thigh_L=(44, 0, 0),
         shin_L=(22, 0, 0), cape=(12, -16, 0), cape_low=(6, 0, 0)),
    dict(root=("loc", 0, -1.4, -1.0), spine=(26, 28, 0), head=(-8, -10, 0),
         upperarm_R=(-50, 0, 0), forearm_R=(-30, 0, 0), upperarm_L=(0, 0, -30),
         forearm_L=(-60, 0, 0), thigh_R=(-56, 0, 0), shin_R=(52, 0, 0), thigh_L=(40, 0, 0),
         shin_L=(22, 0, 0), cape=(10, -12, 0), cape_low=(6, 0, 0)),
    dict(DRECK_GUARD, root=("loc", 0, -0.4, -0.6), spine=(8, 12, 0), upperarm_R=(-40, 0, 0),
         forearm_R=(-60, 0, 0), thigh_R=(-14, 0, 0), shin_R=(16, 0, 0), thigh_L=(10, 0, 0),
         cape=(8, -6, 0)),
])
ACTIONS["rip_back"] = keyed(RIP_BACK, [
    dict(root=("loc", 0, 0.4, -0.6), spine=(10, 40, -6), head=(2, -20, 0),
         upperarm_R=(-60, 0, -70), forearm_R=(-70, 0, 0), upperarm_L=(10, 0, -20),
         forearm_L=(-40, 0, 0), thigh_R=(-24, 0, 0), shin_R=(30, 0, 0), thigh_L=(20, 0, 0),
         shin_L=(16, 0, 0), cape=(6, -20, 0)),
    dict(root=("loc", 0, -0.6, -0.8), spine=(14, -20, 6), head=(2, 10, 0),
         upperarm_R=(-100, 0, 40), forearm_R=(-5, 0, 0), upperarm_L=(30, 0, -30),
         forearm_L=(-30, 0, 0), thigh_R=(-36, 0, 0), shin_R=(36, 0, 0), thigh_L=(30, 0, 0),
         shin_L=(20, 0, 0), cape=(12, 16, 0), cape_low=(8, 0, 0)),
    dict(root=("loc", 0, -0.4, -0.8), spine=(10, -42, 8), head=(4, 20, 0),
         upperarm_R=(-120, 0, 72), forearm_R=(-10, 0, 0), upperarm_L=(36, 0, -30),
         forearm_L=(-30, 0, 0), thigh_R=(-30, 0, 0), shin_R=(32, 0, 0), thigh_L=(28, 0, 0),
         shin_L=(20, 0, 0), cape=(8, 30, 0), cape_low=(6, 0, 0)),
    dict(DRECK_GUARD, root=("loc", 0, 0, -0.4), spine=(4, -10, 0), upperarm_R=(-40, 0, 20),
         forearm_R=(-50, 0, 0), thigh_R=(-12, 0, 0), thigh_L=(10, 0, 0), cape=(4, 6, 0)),
], [(156, 30, 0), (-68, 0, 0), (-49, 0, 0), None])
ACTIONS["twist"] = keyed(TWIST, [
    dict(root=("loc", 0, 1.6, -0.7), spine=(-6, 30, 0), head=(0, -14, 0),
         upperarm_R=(40, 0, 0), forearm_R=(-120, 0, 0), upperarm_L=(-60, 0, -30),
         forearm_L=(-70, 0, 0), thigh_R=(-30, 0, 0), shin_R=(36, 0, 0), thigh_L=(20, 0, 0),
         shin_L=(24, 0, 0), cape=(-8, -14, 0)),
    dict(root=("loc", 0, -3.0, -1.1), spine=(22, 20, 0), head=(-6, -10, 0),
         upperarm_R=(-80, 0, 0), forearm_R=(-8, 0, 0), upperarm_L=(-62, 0, -40),
         forearm_L=(-70, 0, 0), thigh_R=(-66, 0, 0), shin_R=(54, 0, 0), thigh_L=(50, 0, 0),
         shin_L=(14, 0, 0), cape=(12, -12, 0), cape_low=(6, 0, 0)),
    dict(root=("loc", 0, -3.0, -1.1), spine=(24, 26, -6), head=(-6, -12, 0),
         upperarm_R=(-80, 0, 8), forearm_R=(-8, 90, 0), upperarm_L=(-62, 0, -44),
         forearm_L=(-74, 0, 0), thigh_R=(-66, 0, 0), shin_R=(54, 0, 0), thigh_L=(50, 0, 0),
         shin_L=(14, 0, 0), cape=(12, -10, 0), cape_low=(6, 0, 0)),
    dict(DRECK_GUARD, root=("loc", 0, -1.0, -0.6), spine=(8, 12, 0), upperarm_R=(-40, 0, 0),
         forearm_R=(-50, 0, 0), thigh_R=(-20, 0, 0), shin_R=(20, 0, 0), thigh_L=(14, 0, 0),
         cape=(8, -6, 0)),
])
ACTIONS["drag"] = keyed(DRAG, [
    dict(root=("loc", 0, 0.6, -0.8), spine=(10, -40, 6), head=(0, 22, 0),
         upperarm_R=(-80, 0, 60), forearm_R=(-20, 0, 0), upperarm_L=(-60, 0, -20),
         forearm_L=(-40, 0, 0), thigh_R=(30, 0, 0), shin_R=(22, 0, 0), thigh_L=(-30, 0, 0),
         shin_L=(32, 0, 0), cape=(-4, 26, 0)),
    dict(root=("loc", 0, -0.6, -1.0), spine=(18, 8, 0), head=(4, -4, 0),
         upperarm_R=(-90, 0, 4), forearm_R=(-4, 0, 0), upperarm_L=(20, 0, -20),
         forearm_L=(-30, 0, 0), thigh_L=(-46, 0, 0), shin_L=(34, 0, 0), thigh_R=(38, 0, 0),
         shin_R=(18, 0, 0), cape=(16, -6, 0), cape_low=(10, 0, 0)),
    dict(root=("loc", 0.4, -0.8, -1.0), spine=(18, 52, -8), head=(6, -26, 0),
         upperarm_R=(-74, 0, -64), forearm_R=(-16, 0, 0), upperarm_L=(30, 0, -10),
         thigh_L=(-50, 0, 0), shin_L=(30, 0, 0), thigh_R=(40, 0, 0), shin_R=(16, 0, 0),
         cape=(20, -30, 0), cape_low=(14, 0, 0)),
    dict(DRECK_GUARD, root=("loc", 0, -0.2, -0.5), spine=(6, 20, 0), upperarm_R=(-30, 0, -20),
         forearm_R=(-40, 0, 0), thigh_L=(-12, 0, 0), thigh_R=(8, 0, 0), cape=(6, -6, 0)),
], [(0, 0, -150), (0, 0, -80), (0, 0, -40), None])
PLUNGE = 64000
CLINCH = 65000
HAMSTRING = 66000
SHIV_RISE = 67000
SHIV_RUN = 68000
SHOVE_STAB = 69000
# Dreck round 2 (kb/design/weapons.txt Dreck round 2): the plunge coils with both fists stacked
# on the grip at the right hip (the held charge shows it), drives out into a deep lunge, both
# arms locked straight at chest height into the plate seam with the head down behind them (SD3
# Riesz's two hand thrust: one line from the back foot to the point), then wrenches the knife
# out with a twist back; the
# clinch darts in, the guard hand grabs high and pulls while the knife jabs the gut; the
# hamstring ducks, the knife backhand across the hips, cuts out low at the knees and steps
# away; out of the roll the body rises from the tuck, the knife up at the chest (above the
# chin the pasted head hides the hand); off the sprint a flying stab, the body thrown after
# the knife; the riposte shoves the guard open with the free hand, then drives the knife in
# low and turns it (a knee read nowhere at 16x32)
ACTIONS["plunge"] = keyed(PLUNGE, [
    dict(root=("loc", 0, 1.2, -1.0), spine=(14, -30, 0), head=(-6, 20, 0),
         upperarm_R=(40, 0, 10), forearm_R=(-100, 0, 0), upperarm_L=(10, 0, 50),
         forearm_L=(-90, 0, 0), thigh_L=(-40, 0, 0), shin_L=(50, 0, 0), thigh_R=(30, 0, 0),
         shin_R=(40, 0, 0), cape=(-6, 16, 0)),
    dict(root=("loc", 0, -2.6, -1.1), spine=(24, 20, 0), head=(-10, -10, 0),
         upperarm_R=(-92, 0, -14), forearm_R=(-16, 0, 0), upperarm_L=(-92, 0, 14),
         forearm_L=(-16, 0, 0), thigh_L=(-62, 0, 0), shin_L=(40, 0, 0), thigh_R=(60, 0, 0),
         shin_R=(4, 0, 0), cape=(30, 6, 0), cape_low=(20, 0, 0)),
    dict(root=("loc", 0, -3.0, -1.0), spine=(28, 10, 0), head=(-12, -4, 0),
         upperarm_R=(-106, 0, -16), forearm_R=(-4, 0, 0), upperarm_L=(-98, 0, 12),
         forearm_L=(-4, 0, 0), thigh_L=(-64, 0, 0), shin_L=(36, 0, 0), thigh_R=(64, 0, 0),
         shin_R=(0, 0, 0), cape=(32, 6, 0), cape_low=(20, 0, 0)),
    dict(DRECK_GUARD, root=("loc", 0, -1.4, -0.7), spine=(10, -6, 0), upperarm_R=(-40, 0, 0),
         forearm_R=(-60, 0, 0), thigh_L=(-24, 0, 0), shin_L=(20, 0, 0), thigh_R=(16, 0, 0),
         cape=(10, 0, 0)),
])
ACTIONS["clinch"] = keyed(CLINCH, [
    dict(root=("loc", 0, 0.6, -0.9), spine=(10, -10, 0), head=(-4, 6, 0),
         upperarm_R=(30, 0, 10), forearm_R=(-110, 0, 0), upperarm_L=(-30, 0, -30),
         forearm_L=(-60, 0, 0), thigh_R=(-30, 0, 0), shin_R=(40, 0, 0), thigh_L=(24, 0, 0),
         shin_L=(30, 0, 0), cape=(-6, 6, 0)),
    dict(root=("loc", 0, -2.6, -1.0), spine=(20, -6, 0), head=(-8, 4, 0),
         upperarm_R=(-40, 0, 10), forearm_R=(-70, 0, 0), upperarm_L=(-115, 0, -10),
         forearm_L=(-10, 0, 0), thigh_R=(-60, 0, 0), shin_R=(50, 0, 0), thigh_L=(46, 0, 0),
         shin_L=(14, 0, 0), cape=(24, 0, 0), cape_low=(16, 0, 0)),
    dict(root=("loc", 0, -2.2, -1.0), spine=(-4, 14, 0), head=(-2, -6, 0),
         upperarm_R=(-70, 0, 0), forearm_R=(-20, 0, 0), upperarm_L=(-90, 0, -20),
         forearm_L=(-60, 0, 0), thigh_R=(-60, 0, 0), shin_R=(50, 0, 0), thigh_L=(46, 0, 0),
         shin_L=(14, 0, 0), cape=(20, -6, 0), cape_low=(14, 0, 0)),
    dict(DRECK_GUARD, root=("loc", 0, -1.0, -0.6), spine=(8, 12, 0), upperarm_R=(-40, 0, 0),
         forearm_R=(-50, 0, 0), thigh_R=(-20, 0, 0), shin_R=(20, 0, 0), thigh_L=(14, 0, 0),
         cape=(8, -6, 0)),
])
ACTIONS["hamstring"] = keyed(HAMSTRING, [
    dict(root=("loc", 0, 0.2, -1.2), spine=(22, 40, -6), head=(-6, -20, 0),
         upperarm_R=(-30, 0, -60), forearm_R=(-70, 0, 0), upperarm_L=(10, 0, -30),
         forearm_L=(-40, 0, 0), thigh_R=(-50, 0, 0), shin_R=(80, 0, 0), thigh_L=(20, 0, 0),
         shin_L=(60, 0, 0), cape=(-4, -16, 0)),
    dict(root=("loc", 0, -0.6, -1.4), spine=(30, -30, 6), head=(-12, 16, 0),
         upperarm_R=(-70, 0, 60), forearm_R=(-5, 0, 0), upperarm_L=(-40, 0, -30),
         forearm_L=(-60, 0, 0), thigh_R=(-60, 0, 0), shin_R=(70, 0, 0), thigh_L=(40, 0, 0),
         shin_L=(50, 0, 0), cape=(16, 20, 0), cape_low=(10, 0, 0)),
    dict(root=("loc", 0, 0.8, -1.0), spine=(12, -40, 6), head=(-4, 24, 0),
         upperarm_R=(-50, 0, 80), forearm_R=(-10, 0, 0), upperarm_L=(-60, 0, -24),
         forearm_L=(-70, 0, 0), thigh_R=(-20, 0, 0), shin_R=(40, 0, 0), thigh_L=(40, 0, 0),
         shin_L=(30, 0, 0), cape=(-10, 26, 0)),
    dict(DRECK_GUARD, root=("loc", 0, 0.6, -0.6), spine=(6, -6, 0), upperarm_R=(-40, 0, 20),
         forearm_R=(-50, 0, 0), thigh_R=(-10, 0, 0), thigh_L=(14, 0, 0), shin_L=(12, 0, 0),
         cape=(-4, 6, 0)),
])
ACTIONS["shiv_rise"] = keyed(SHIV_RISE, [
    dict(root=("loc", 0, 0, -1.5), spine=(36, 10, 0), head=(-14, 0, 0),
         upperarm_R=(20, 0, 0), forearm_R=(-100, 0, 0), upperarm_L=(-30, 0, -20),
         forearm_L=(-80, 0, 0), thigh_R=(-70, 0, 0), shin_R=(100, 0, 0), thigh_L=(30, 0, 0),
         shin_L=(80, 0, 0), cape=(30, 0, 0), cape_low=(20, 0, 0)),
    dict(root=("loc", 0, -1.8, -0.7), spine=(6, 24, 0), head=(-4, -10, 0),
         upperarm_R=(-100, 0, 0), forearm_R=(-10, 0, 0), upperarm_L=(20, 0, -30),
         forearm_L=(-40, 0, 0), thigh_R=(-50, 0, 0), shin_R=(30, 0, 0), thigh_L=(34, 0, 0),
         shin_L=(20, 0, 0), cape=(10, -10, 0), cape_low=(6, 0, 0)),
    dict(root=("loc", 0, -2.0, -0.6), spine=(4, 28, 0), head=(-2, -12, 0),
         upperarm_R=(-96, 0, 0), forearm_R=(-24, 0, 0), upperarm_L=(24, 0, -30),
         forearm_L=(-40, 0, 0), thigh_R=(-50, 0, 0), shin_R=(26, 0, 0), thigh_L=(34, 0, 0),
         shin_L=(18, 0, 0), cape=(6, -10, 0), cape_low=(4, 0, 0)),
    dict(DRECK_GUARD, root=("loc", 0, -0.6, -0.5), spine=(6, 12, 0), upperarm_R=(-40, 0, 0),
         forearm_R=(-60, 0, 0), thigh_R=(-14, 0, 0), shin_R=(14, 0, 0), thigh_L=(10, 0, 0),
         cape=(6, -6, 0)),
])
ACTIONS["shiv_run"] = keyed(SHIV_RUN, [
    dict(root=("loc", 0, 0.4, -0.9), spine=(26, -10, 0), head=(-14, 6, 0),
         upperarm_R=(60, 0, 10), forearm_R=(-30, 0, 0), upperarm_L=(-50, 0, -20),
         forearm_L=(-40, 0, 0), thigh_R=(-60, 0, 0), shin_R=(60, 0, 0), thigh_L=(40, 0, 0),
         shin_L=(50, 0, 0), cape=(30, 0, 0), cape_low=(24, 0, 0)),
    dict(root=("loc", 0, -3.0, -1.0), spine=(30, 26, 0), head=(-16, -12, 0),
         upperarm_R=(-100, 0, 0), forearm_R=(0, 0, 0), upperarm_L=(40, 0, -20),
         forearm_L=(-20, 0, 0), thigh_R=(-70, 0, 0), shin_R=(40, 0, 0), thigh_L=(56, 0, 0),
         shin_L=(30, 0, 0), cape=(36, -10, 0), cape_low=(26, 0, 0)),
    dict(root=("loc", 0, -3.0, -0.9), spine=(24, 24, 0), head=(-14, -12, 0),
         upperarm_R=(-90, 0, 0), forearm_R=(-20, 0, 0), upperarm_L=(30, 0, -30),
         forearm_L=(-30, 0, 0), thigh_R=(-60, 0, 0), shin_R=(60, 0, 0), thigh_L=(50, 0, 0),
         shin_L=(20, 0, 0), cape=(26, -8, 0), cape_low=(20, 0, 0)),
    dict(DRECK_GUARD, root=("loc", 0, -1.0, -0.6), spine=(10, 12, 0), upperarm_R=(-40, 0, 0),
         forearm_R=(-60, 0, 0), thigh_R=(-24, 0, 0), shin_R=(24, 0, 0), thigh_L=(16, 0, 0),
         cape=(12, -6, 0)),
])
ACTIONS["shove_stab"] = keyed(SHOVE_STAB, [
    dict(root=("loc", 0, -0.6, -0.5), spine=(10, -16, 0), head=(-2, 8, 0),
         upperarm_R=(40, 0, 10), forearm_R=(-90, 0, 0), upperarm_L=(-90, 0, -6),
         forearm_L=(0, 0, 0), thigh_R=(-30, 0, 0), shin_R=(24, 0, 0), thigh_L=(24, 0, 0),
         shin_L=(16, 0, 0), cape=(8, 8, 0)),
    dict(root=("loc", 0, -2.6, -1.2), spine=(24, 24, 0), head=(-8, -12, 0),
         upperarm_R=(-90, 0, 0), forearm_R=(-5, 0, 0), upperarm_L=(20, 0, -30),
         forearm_L=(-30, 0, 0), thigh_R=(-64, 0, 0), shin_R=(54, 0, 0), thigh_L=(50, 0, 0),
         shin_L=(14, 0, 0), cape=(20, -12, 0), cape_low=(12, 0, 0)),
    dict(root=("loc", 0, -2.6, -1.2), spine=(26, 28, -6), head=(-8, -14, 0),
         upperarm_R=(-88, 0, 8), forearm_R=(-8, 90, 0), upperarm_L=(16, 0, -34),
         forearm_L=(-40, 0, 0), thigh_R=(-64, 0, 0), shin_R=(54, 0, 0), thigh_L=(50, 0, 0),
         shin_L=(14, 0, 0), cape=(18, -10, 0), cape_low=(10, 0, 0)),
    dict(DRECK_GUARD, root=("loc", 0, -1.0, -0.6), spine=(8, 12, 0), upperarm_R=(-40, 0, 0),
         forearm_R=(-60, 0, 0), thigh_R=(-20, 0, 0), shin_R=(20, 0, 0), thigh_L=(14, 0, 0),
         cape=(8, -6, 0)),
])
CHAIN_LASH = 42000
CHAIN_BACK = 43000
CHAIN_WHIRL = 44000
CHAIN_CAST = 45000
CHAIN_SLAM = 46000
# Well Chain (kb/design/weapons.txt Well Chain moves): the chain in the right hand, swung from the
# shoulder with the whole torso; the lash winds far back right and whips flat at shoulder
# height across to the left, the back lash comes back out from across the chest, the whirl
# circles the hand out at head height on a wide stance (a quarter turn a frame, the chibi arm
# cannot clear the head), the cast cocks low behind the hip and throws straight out, then
# pulls hand to chest (the reel holds it), the slam arches back with the chain high behind
# and brings it over the top into a crouch
# the free hand hangs low at the side: a raised or reaching sleeve read as the chain's hand
# (the user 2026-12-10)
CHAIN_FREE = dict(upperarm_L=(10, 0, -6), forearm_L=(-12, 0, 0))
ACTIONS["chain_lash"] = keyed(CHAIN_LASH, [
    dict(CHAIN_FREE, root=("loc", 0, 0.8, -0.8), spine=(-4, -45, 4), head=(0, 25, 0),
         upperarm_R=(20, 0, 95), forearm_R=(-30, 0, 0), thigh_R=(30, 0, 0), shin_R=(24, 0, 0),
         thigh_L=(-36, 0, 0), shin_L=(40, 0, 0), cape=(-4, 30, 0)),
    dict(CHAIN_FREE, root=("loc", 0, -0.8, -1.2), spine=(6, 20, -2), head=(2, -10, 0),
         upperarm_R=(-85, 0, 20), forearm_R=(0, 0, 0), thigh_L=(-50, 0, 0), shin_L=(44, 0, 0),
         thigh_R=(40, 0, 0), shin_R=(26, 0, 0), cape=(16, -20, 0), cape_low=(12, 0, 0)),
    dict(CHAIN_FREE, root=("loc", 0.4, -0.8, -1.2), spine=(4, 55, -6), head=(2, -25, 0),
         upperarm_R=(-80, 0, -60), forearm_R=(-5, 0, 0), thigh_L=(-48, 0, 0), shin_L=(42, 0, 0),
         thigh_R=(40, 0, 0), shin_R=(24, 0, 0), cape=(22, -36, 0), cape_low=(16, 0, 0)),
    dict(CHAIN_FREE, spine=(4, 20, 0), upperarm_R=(-40, 0, -30), forearm_R=(-30, 0, 0),
         thigh_L=(-12, 0, 0), thigh_R=(8, 0, 0), cape=(6, -6, 0)),
], [(0, 0, -150), (0, 0, -90), (0, 0, -40), None])
ACTIONS["chain_back"] = keyed(CHAIN_BACK, [
    dict(CHAIN_FREE, root=("loc", 0, -0.4, -0.6), spine=(4, 50, -6), head=(2, -25, 0),
         upperarm_R=(-70, 0, -75), forearm_R=(-50, 0, 0), thigh_L=(-40, 0, 0), shin_L=(36, 0, 0),
         thigh_R=(30, 0, 0), shin_R=(24, 0, 0), cape=(18, -30, 0), cape_low=(12, 0, 0)),
    dict(CHAIN_FREE, root=("loc", 0, 0.4, -0.7), spine=(6, -10, 2), head=(0, 6, 0),
         upperarm_R=(-90, 0, 10), forearm_R=(0, 0, 0), thigh_R=(-44, 0, 0), shin_R=(42, 0, 0),
         thigh_L=(36, 0, 0), shin_L=(26, 0, 0), cape=(10, 20, 0)),
    dict(CHAIN_FREE, root=("loc", 0, 1.0, -0.7), spine=(2, -50, 6), head=(0, 25, 0),
         upperarm_R=(-60, 0, 90), forearm_R=(-5, 0, 0), thigh_R=(-40, 0, 0), shin_R=(38, 0, 0),
         thigh_L=(30, 0, 0), shin_L=(28, 0, 0), cape=(-6, 36, 0)),
    dict(CHAIN_FREE, spine=(2, -15, 0), upperarm_R=(-30, 0, 30), forearm_R=(-30, 0, 0),
         thigh_R=(-10, 0, 0), thigh_L=(8, 0, 0), cape=(4, 6, 0)),
], [(0, 0, -20), (0, 0, -100), (0, 0, -165), None])
WHIRL_LEGS = dict(CHAIN_FREE, root=("loc", 0, 0, -0.3), spine=(-6, 0, 0), head=(-4, 0, 0),
                  thigh_R=(-14, 0, 6),
                  shin_R=(18, 0, 0), thigh_L=(14, 0, -6), shin_L=(14, 0, 0))
ACTIONS["chain_whirl"] = keyed(CHAIN_WHIRL, [
    dict(WHIRL_LEGS, spine=(-6, -15, 2), upperarm_R=(-40, 0, 140), forearm_R=(-40, 0, 0),
         cape=(-6, 10, 0)),
    dict(WHIRL_LEGS, spine=(-6, 0, 4), upperarm_R=(0, 0, 155), forearm_R=(-40, 0, 0),
         cape=(-4, 0, 0)),
    dict(WHIRL_LEGS, spine=(-6, 15, 2), upperarm_R=(40, 0, 140), forearm_R=(-40, 0, 0),
         cape=(-6, -10, 0)),
    dict(WHIRL_LEGS, spine=(-6, 0, 0), upperarm_R=(0, 0, 125), forearm_R=(-40, 0, 0),
         cape=(-8, 0, 0)),
])
ACTIONS["chain_cast"] = keyed(CHAIN_CAST, [
    dict(CHAIN_FREE, root=("loc", 0, 1.2, -0.4), spine=(-4, -35, 0), head=(0, 20, 0),
         upperarm_R=(50, 0, 20), forearm_R=(-40, 0, 0), thigh_R=(20, 0, 0), shin_R=(30, 0, 0),
         thigh_L=(-30, 0, 0), shin_L=(30, 0, 0), cape=(-8, 16, 0), cape_low=(-16, 0, 0)),
    dict(CHAIN_FREE, root=("loc", 0, -2.4, -0.8), spine=(14, 20, 0), head=(-6, -10, 0),
         upperarm_R=(-95, 0, 0), forearm_R=(0, 0, 0), thigh_R=(-60, 0, 0), shin_R=(44, 0, 0),
         thigh_L=(46, 0, 0), shin_L=(10, 0, 0), cape=(20, -6, 0), cape_low=(14, 0, 0)),
    dict(CHAIN_FREE, root=("loc", 0, -2.2, -0.7), spine=(12, 16, 0), head=(-6, -8, 0),
         upperarm_R=(-90, 0, 4), forearm_R=(-4, 0, 0), thigh_R=(-56, 0, 0), shin_R=(42, 0, 0),
         thigh_L=(42, 0, 0), shin_L=(10, 0, 0), cape=(16, -4, 0), cape_low=(10, 0, 0)),
    dict(CHAIN_FREE, root=("loc", 0, 0.6, -0.8), spine=(-6, -10, 0), head=(0, 6, 0),
         upperarm_R=(-20, 0, 10), forearm_R=(-110, 0, 0), thigh_R=(-20, 0, 0), shin_R=(30, 0, 0),
         thigh_L=(26, 0, 0), shin_L=(10, 0, 0), cape=(-6, 0, 0), cape_low=(-16, 0, 0)),
], [None, (-78, 0, 0), (-73, 0, 0), (-40, 0, 0)])
ACTIONS["chain_slam"] = keyed(CHAIN_SLAM, [
    dict(CHAIN_FREE, root=("loc", 0, 0.8, 0.2), spine=(-20, 0, 0), head=(-8, 0, 0),
         upperarm_R=(-200, 0, 10), forearm_R=(-40, 0, 0), thigh_R=(-20, 0, 0), shin_R=(20, 0, 0),
         thigh_L=(14, 0, 0), cape=(-20, 0, 0), cape_low=(-14, 0, 0)),
    dict(CHAIN_FREE, root=("loc", 0, -0.6, -0.6), spine=(10, 0, 0), head=(4, 0, 0),
         upperarm_R=(-150, 0, 0), forearm_R=(-10, 0, 0), thigh_R=(-40, 0, 0), shin_R=(36, 0, 0),
         thigh_L=(30, 0, 0), shin_L=(30, 0, 0), cape=(10, 0, 0)),
    dict(CHAIN_FREE, root=("loc", 0, -1.4, -1.6), spine=(36, 0, 0), head=(14, 0, 0),
         upperarm_R=(-50, 0, -6), forearm_R=(0, 0, 0), thigh_R=(-62, 0, 0), shin_R=(50, 0, 0),
         thigh_L=(48, 0, 0), shin_L=(56, 0, 0), cape=(40, 0, 0), cape_low=(30, 0, 0)),
    dict(CHAIN_FREE, root=("loc", 0, -0.6, -0.6), spine=(14, 0, 0), upperarm_R=(-30, 0, 0),
         forearm_R=(-40, 0, 0), thigh_R=(-18, 0, 0), thigh_L=(12, 0, 0), cape=(10, 0, 0),
         cape_low=(6, 0, 0)),
], [(-112, 0, 0), (-92, 0, 0), (-96, 0, 0), None])

SHEARS_CROSS = 47000
SHEARS_BACK = 48000
SHEARS_SNAP = 49000
SHEARS_SHEAR = 50000
SHEARS_RUN = 51000
# Shears (kb/design/weapons.txt Shears moves), a blade in each hand (Hawkeye, SD3: the arms reach wide
# off the body so both blades read, a low crouched stance, one hand forward and one back on a
# cut). The snip cuts with the right blade across, then the left (the second cut, frame 2); the
# back cross flings both out backhand from across the chest, right then left; the snap raises
# both up and out in a V at head height (overhead hid the hands behind the head) and brings
# them down crossing into an X; the shear spreads both wide to the
# sides and closes them like scissors in front, held (the grip); the run coils low with both
# blades back and darts, the right blade leading, the left trailing the cut
SHEARS_GUARD = dict(upperarm_R=(-30, 0, 40), forearm_R=(-50, 0, 0), upperarm_L=(-30, 0, -40),
                    forearm_L=(-50, 0, 0))
CROUCH = dict(thigh_R=(-20, 0, 0), shin_R=(30, 0, 0), thigh_L=(16, 0, 0), shin_L=(26, 0, 0))
ACTIONS["daggers_cross"] = keyed(SHEARS_CROSS, [
    dict(CROUCH, root=("loc", 0, 0.4, -0.9), spine=(10, -25, 0), head=(0, 12, 0),
         upperarm_R=(0, 0, 80), forearm_R=(-40, 0, 0), upperarm_L=(-60, 0, -30),
         forearm_L=(-40, 0, 0), cape=(-4, 12, 0)),
    dict(root=("loc", 0, -1.0, -1.1), spine=(12, 30, 0), head=(2, -14, 0),
         upperarm_R=(-85, 0, -50), forearm_R=(-5, 0, 0), upperarm_L=(10, 0, -60),
         forearm_L=(-40, 0, 0), thigh_R=(-36, 0, 0), shin_R=(34, 0, 0), thigh_L=(28, 0, 0),
         shin_L=(20, 0, 0), cape=(14, -16, 0), cape_low=(10, 0, 0)),
    dict(root=("loc", 0, -1.4, -0.8), spine=(12, -30, 0), head=(2, 14, 0),
         upperarm_L=(-85, 0, 50), forearm_L=(-5, 0, 0), upperarm_R=(10, 0, 60),
         forearm_R=(-40, 0, 0), thigh_L=(-36, 0, 0), shin_L=(34, 0, 0), thigh_R=(28, 0, 0),
         shin_R=(20, 0, 0), cape=(14, 16, 0), cape_low=(10, 0, 0)),
    dict(SHEARS_GUARD, **CROUCH, root=("loc", 0, -0.6, -0.7), spine=(8, 0, 0),
         cape=(6, 0, 0)),
])
ACTIONS["daggers_back"] = keyed(SHEARS_BACK, [
    dict(CROUCH, root=("loc", 0, 0.2, -0.8), spine=(8, 0, 0), upperarm_R=(-70, 0, -60),
         forearm_R=(-60, 0, 0), upperarm_L=(-70, 0, 60), forearm_L=(-60, 0, 0),
         cape=(-4, 0, 0)),
    dict(root=("loc", 0, -0.8, -1.0), spine=(10, -30, 0), head=(0, 14, 0),
         upperarm_R=(-80, 0, 70), forearm_R=(-5, 0, 0), upperarm_L=(-70, 0, 60),
         forearm_L=(-60, 0, 0), thigh_L=(-34, 0, 0), shin_L=(32, 0, 0), thigh_R=(26, 0, 0),
         shin_R=(20, 0, 0), cape=(12, 18, 0), cape_low=(8, 0, 0)),
    dict(root=("loc", 0, -1.2, -1.0), spine=(10, 30, 0), head=(0, -14, 0),
         upperarm_L=(-80, 0, -70), forearm_L=(-5, 0, 0), upperarm_R=(-40, 0, 80),
         forearm_R=(-20, 0, 0), thigh_R=(-34, 0, 0), shin_R=(32, 0, 0), thigh_L=(26, 0, 0),
         shin_L=(20, 0, 0), cape=(12, -18, 0), cape_low=(8, 0, 0)),
    dict(SHEARS_GUARD, **CROUCH, root=("loc", 0, -0.4, -0.7), spine=(8, 0, 0),
         cape=(6, 0, 0)),
])
ACTIONS["daggers_snap"] = keyed(SHEARS_SNAP, [
    dict(root=("loc", 0, 0.8, 0.0), spine=(-14, 0, 0), head=(-6, 0, 0),
         upperarm_R=(0, 0, 145), forearm_R=(-30, 0, 0), upperarm_L=(0, 0, -145),
         forearm_L=(-30, 0, 0), thigh_R=(-14, 0, 0), thigh_L=(12, 0, 0), cape=(-14, 0, 0),
         cape_low=(-8, 0, 0)),
    dict(root=("loc", 0, -1.6, -1.2), spine=(20, 0, 0), head=(6, 0, 0),
         upperarm_R=(-80, 0, -30), forearm_R=(-10, 0, 0), upperarm_L=(-80, 0, 30),
         forearm_L=(-10, 0, 0), thigh_R=(-46, 0, 0), shin_R=(40, 0, 0), thigh_L=(34, 0, 0),
         shin_L=(24, 0, 0), cape=(20, 0, 0), cape_low=(14, 0, 0)),
    dict(root=("loc", 0, -1.8, -1.3), spine=(24, 0, 0), head=(8, 0, 0),
         upperarm_R=(-60, 0, -36), forearm_R=(-20, 0, 0), upperarm_L=(-60, 0, 36),
         forearm_L=(-20, 0, 0), thigh_R=(-48, 0, 0), shin_R=(42, 0, 0), thigh_L=(36, 0, 0),
         shin_L=(26, 0, 0), cape=(22, 0, 0), cape_low=(16, 0, 0)),
    dict(SHEARS_GUARD, **CROUCH, root=("loc", 0, -0.8, -0.7), spine=(10, 0, 0),
         cape=(8, 0, 0)),
])
ACTIONS["daggers_shear"] = keyed(SHEARS_SHEAR, [
    dict(root=("loc", 0, 0.3, -0.7), spine=(-6, 0, 0), head=(-2, 0, 0),
         upperarm_R=(20, 0, 100), forearm_R=(-20, 0, 0), upperarm_L=(20, 0, -100),
         forearm_L=(-20, 0, 0), thigh_R=(-40, 0, 0), shin_R=(56, 0, 0), thigh_L=(30, 0, 0),
         shin_L=(46, 0, 0), cape=(8, 0, 0), cape_low=(6, 0, 0)),
    dict(root=("loc", 0, -2.0, -1.2), spine=(18, 0, 0), head=(4, 0, 0),
         upperarm_R=(-95, 0, -20), forearm_R=(0, 0, 0), upperarm_L=(-95, 0, 20),
         forearm_L=(0, 0, 0), thigh_R=(-56, 0, 0), shin_R=(44, 0, 0), thigh_L=(42, 0, 0),
         shin_L=(20, 0, 0), cape=(20, 0, 0), cape_low=(14, 0, 0)),
    dict(root=("loc", 0, -2.0, -1.2), spine=(16, 0, 0), head=(4, 0, 0),
         upperarm_R=(-85, 0, -14), forearm_R=(-30, 0, 0), upperarm_L=(-85, 0, 14),
         forearm_L=(-30, 0, 0), thigh_R=(-56, 0, 0), shin_R=(44, 0, 0), thigh_L=(42, 0, 0),
         shin_L=(20, 0, 0), cape=(16, 0, 0), cape_low=(12, 0, 0)),
    dict(SHEARS_GUARD, **CROUCH, root=("loc", 0, -1.0, -0.8), spine=(10, 0, 0),
         cape=(8, 0, 0)),
])
ACTIONS["daggers_run"] = keyed(SHEARS_RUN, [
    dict(root=("loc", 0, 1.2, -1.1), spine=(24, 0, 0), head=(-10, 0, 0),
         upperarm_R=(50, 0, 20), forearm_R=(-20, 0, 0), upperarm_L=(50, 0, -20),
         forearm_L=(-20, 0, 0), thigh_R=(-50, 0, 0), shin_R=(70, 0, 0), thigh_L=(-30, 0, 0),
         shin_L=(60, 0, 0), cape=(-6, 0, 0), cape_low=(-4, 0, 0)),
    dict(root=("loc", 0, -2.0, -0.9), spine=(30, 10, 0), head=(-14, -6, 0),
         upperarm_R=(-90, 0, 0), forearm_R=(0, 0, 0), upperarm_L=(50, 0, -10),
         forearm_L=(-10, 0, 0), thigh_R=(-60, 0, 0), shin_R=(30, 0, 0), thigh_L=(50, 0, 0),
         shin_L=(30, 0, 0), cape=(24, 0, 0), cape_low=(16, 0, 0)),
    dict(root=("loc", 0, -2.4, -1.0), spine=(28, -10, 0), head=(-14, 6, 0),
         upperarm_R=(60, 0, 10), forearm_R=(-10, 0, 0), upperarm_L=(60, 0, -10),
         forearm_L=(-10, 0, 0), thigh_L=(-60, 0, 0), shin_L=(30, 0, 0), thigh_R=(50, 0, 0),
         shin_R=(30, 0, 0), cape=(26, 0, 0), cape_low=(18, 0, 0)),
    dict(SHEARS_GUARD, **CROUCH, root=("loc", 0, -0.6, -1.0), spine=(14, 0, 0),
         cape=(10, 0, 0)),
])
SHEARS = ("daggers_cross", "daggers_back", "daggers_snap", "daggers_shear", "daggers_run")

MAUL_SWING = 52000
MAUL_BACK = 53000
MAUL_SLAM = 54000
MAUL_SPIN = 55000
MAUL_DROP = 56000
# Boulderhead (kb/design/weapons.txt Boulderhead moves), both hands on the mast close together, the
# stone far out (SD3 Kevin and Duran, SoM Randi: weight in a wide low stance, a big twist, the
# follow through carried past). The pendulum winds far back on the right and drags the stone
# across the front to the left, the body pulled on past the hit; the back swing comes back out
# from the left to the right; the crush lifts the stone behind the head arched back and drives
# it down just ahead, knees deep; the spin turns the body round with the stone at arm's length,
# leaning back against it; the drop stretches the stone straight up on the toes and slams it
# into the ground, deeper than the crush
ACTIONS["maul_swing"] = keyed(MAUL_SWING, [
    dict(root=("loc", 0, 1.4, -0.86), spine=(18, -72, 6), head=(0, 40, 0),
         upperarm_R=(40, 0, 30), forearm_R=(-10, 0, 0), upperarm_L=(-30, 0, 10),
         forearm_L=(-50, 0, 0), thigh_R=(36, 0, 0), shin_R=(30, 0, 0), thigh_L=(-30, 0, 0),
         shin_L=(36, 0, 0), cape=(20, 34, 0), cape_low=(14, 0, 0)),
    dict(root=("loc", 0, -1.0, -0.94), spine=(28, 20, -4), head=(4, -12, 0),
         upperarm_R=(-75, 0, -10), forearm_R=(0, 0, 0), upperarm_L=(-60, 0, 30),
         forearm_L=(-20, 0, 0), thigh_L=(-56, 0, 0), shin_L=(48, 0, 0), thigh_R=(44, 0, 0),
         shin_R=(28, 0, 0), cape=(18, -20, 0), cape_low=(14, 0, 0)),
    dict(root=("loc", 0.8, -1.2, -0.9), spine=(26, 70, -12), head=(6, -36, 0),
         upperarm_R=(-55, 0, -80), forearm_R=(-20, 0, 0), upperarm_L=(35, 0, -20),
         forearm_L=(-10, 0, 0), thigh_L=(-52, 0, 0), shin_L=(44, 0, 0), thigh_R=(42, 0, 0),
         shin_R=(26, 0, 0), cape=(24, -44, 0), cape_low=(18, 0, 0)),
    dict(root=("loc", 0, -0.4, -0.4), spine=(14, 30, 0), upperarm_R=(-40, 0, -30),
         forearm_R=(-30, 0, 0), upperarm_L=(-30, 0, 40), forearm_L=(-40, 0, 0),
         thigh_L=(-16, 0, 0), thigh_R=(10, 0, 0), cape=(8, -10, 0)),
], [(0, 0, -165), (0, 0, -90), (0, 0, -20), None])
ACTIONS["maul_back"] = keyed(MAUL_BACK, [
    dict(root=("loc", 0, -0.2, -0.78), spine=(18, 60, -8), head=(4, -30, 0),
         upperarm_R=(-60, 0, -75), forearm_R=(-30, 0, 0), upperarm_L=(25, 0, -10),
         forearm_L=(-20, 0, 0), thigh_L=(-44, 0, 0), shin_L=(40, 0, 0), thigh_R=(34, 0, 0),
         shin_R=(26, 0, 0), cape=(18, -32, 0), cape_low=(12, 0, 0)),
    dict(root=("loc", 0, 0.4, -0.9), spine=(26, -20, 4), head=(0, 10, 0),
         upperarm_R=(-80, 0, 0), forearm_R=(0, 0, 0), upperarm_L=(-60, 0, 40),
         forearm_L=(-10, 0, 0), thigh_R=(-50, 0, 0), shin_R=(46, 0, 0), thigh_L=(40, 0, 0),
         shin_L=(28, 0, 0), cape=(12, 22, 0), cape_low=(8, 0, 0)),
    dict(root=("loc", 0, 1.2, -0.86), spine=(22, -72, 8), head=(0, 38, 0),
         upperarm_R=(40, 0, 30), forearm_R=(-10, 0, 0), upperarm_L=(-50, 0, -20),
         forearm_L=(-30, 0, 0), thigh_R=(-30, 0, 0), shin_R=(34, 0, 0), thigh_L=(34, 0, 0),
         shin_L=(28, 0, 0), cape=(20, 40, 0), cape_low=(14, 0, 0)),
    dict(root=("loc", 0, 0.4, -0.4), spine=(8, -14, 0), upperarm_R=(-30, 0, -30),
         forearm_R=(-30, 0, 0), upperarm_L=(-30, 0, 40), forearm_L=(-40, 0, 0),
         thigh_R=(-12, 0, 0), thigh_L=(10, 0, 0), cape=(4, 8, 0)),
], [(0, 0, -20), (0, 0, -100), (0, 0, -170), None])
ACTIONS["maul_slam"] = keyed(MAUL_SLAM, [
    dict(root=("loc", 0, 0.8, 0.4), spine=(-26, 0, 0), head=(-8, 0, 0),
         upperarm_R=(-190, 0, 40), forearm_R=(-50, 0, 0), upperarm_L=(-182, 0, -40),
         forearm_L=(-56, 0, 0), thigh_R=(-10, 0, 0), shin_R=(10, 0, 0), thigh_L=(8, 0, 0),
         cape=(-24, 0, 0), cape_low=(-16, 0, 0)),
    dict(root=("loc", 0, -1.6, -1.3), spine=(32, 0, 0), head=(12, 0, 0),
         upperarm_R=(-36, 0, -45), forearm_R=(-4, 0, 0), upperarm_L=(-30, 0, 45),
         forearm_L=(-6, 0, 0), thigh_R=(-58, 0, 0), shin_R=(50, 0, 0), thigh_L=(44, 0, 0),
         shin_L=(50, 0, 0), cape=(38, 0, 0), cape_low=(28, 0, 0)),
    dict(root=("loc", 0, -1.8, -1.35), spine=(34, 0, 0), head=(14, 0, 0),
         upperarm_R=(-22, 0, -45), forearm_R=(-8, 0, 0), upperarm_L=(-18, 0, 45),
         forearm_L=(-10, 0, 0), thigh_R=(-52, 0, 0), shin_R=(46, 0, 0), thigh_L=(44, 0, 0),
         shin_L=(54, 0, 0), cape=(44, 0, 0), cape_low=(34, 0, 0)),
    dict(root=("loc", 0, -0.8, -0.6), spine=(20, 0, 0), upperarm_R=(-34, 0, -50),
         forearm_R=(-40, 0, 0), upperarm_L=(-26, 0, 50), forearm_L=(-44, 0, 0),
         thigh_R=(-24, 0, 0), shin_R=(20, 0, 0), thigh_L=(16, 0, 0), shin_L=(14, 0, 0),
         cape=(14, 0, 0), cape_low=(8, 0, 0)),
], [(-112, 0, 0), (-92, 0, 0), (-96, 0, 0), None])
MAUL_OUT = dict(upperarm_R=(-80, 0, -45), forearm_R=(0, 0, 0), upperarm_L=(-76, 0, 50),
                forearm_L=(-10, 0, 0))
ACTIONS["maul_spin"] = keyed(MAUL_SPIN, [
    dict(root=("loc", 0, 1.0, -0.82), pivot=(0, 70, 0), spine=(16, -30, 0), head=(0, 20, 0),
         upperarm_R=(20, 0, 0), forearm_R=(-10, 0, 0), upperarm_L=(-20, 0, 80),
         forearm_L=(-40, 0, 0), thigh_R=(16, 0, 0), shin_R=(20, 0, 0), thigh_L=(-40, 0, 0),
         shin_L=(44, 0, 0), cape=(-6, 30, 0)),
    dict(MAUL_OUT, root=("loc", 0, 0, -0.86), pivot=(0, 0, 0), spine=(-10, 0, 0),
         head=(-4, 0, 0), thigh_R=(-40, 0, 0), shin_R=(40, 0, 0), thigh_L=(18, 0, 0),
         shin_L=(24, 0, 0), cape=(20, -30, 0), cape_low=(14, 0, 0)),
    dict(MAUL_OUT, root=("loc", 0.6, -0.4, -0.86), pivot=(0, -70, 0), spine=(-12, 10, 0),
         head=(-4, -10, 0), thigh_L=(-42, 0, 0), shin_L=(40, 0, 0), thigh_R=(36, 0, 0),
         shin_R=(34, 0, 0), cape=(16, -46, 0), cape_low=(12, 0, 0)),
    dict(root=("loc", 0, -0.2, -0.5), pivot=(0, -20, 0), spine=(10, 10, 0),
         upperarm_R=(-40, 0, -20), forearm_R=(-30, 0, 0), upperarm_L=(-24, 0, 30),
         forearm_L=(-40, 0, 0), thigh_L=(-16, 0, 0), thigh_R=(12, 0, 0), cape=(8, -14, 0)),
], [(0, 0, -150), (0, 0, -80), (0, 0, -30), None])
ACTIONS["maul_drop"] = keyed(MAUL_DROP, [
    dict(root=("loc", 0, 0.4, 0.9), spine=(-14, 0, 0), head=(-12, 0, 0),
         upperarm_R=(-160, 0, 40), forearm_R=(-6, 0, 0), upperarm_L=(-156, 0, -40),
         forearm_L=(-8, 0, 0), thigh_R=(-4, 0, 0), thigh_L=(4, 0, 0), cape=(-18, 0, 0),
         cape_low=(-12, 0, 0)),
    dict(root=("loc", 0, -1.4, -1.4), spine=(34, 0, 0), head=(12, 0, 0),
         upperarm_R=(-40, 0, -45), forearm_R=(-2, 0, 0), upperarm_L=(-34, 0, 45),
         forearm_L=(-2, 0, 0), thigh_R=(-60, 0, 0), shin_R=(52, 0, 0), thigh_L=(46, 0, 0),
         shin_L=(52, 0, 0), cape=(40, 0, 0), cape_low=(30, 0, 0)),
    dict(root=("loc", 0, -1.6, -1.4), spine=(40, 0, 0), head=(16, 0, 0),
         upperarm_R=(-18, 0, -45), forearm_R=(-4, 0, 0), upperarm_L=(-14, 0, 45),
         forearm_L=(-4, 0, 0), thigh_R=(-54, 0, 0), shin_R=(48, 0, 0), thigh_L=(44, 0, 0),
         shin_L=(50, 0, 0), cape=(48, 0, 0), cape_low=(38, 0, 0)),
    dict(root=("loc", 0, -1.0, -0.78), spine=(30, 0, 0), head=(8, 0, 0),
         upperarm_R=(-28, 0, -50), forearm_R=(-30, 0, 0), upperarm_L=(-22, 0, 50),
         forearm_L=(-34, 0, 0), thigh_R=(-34, 0, 0), shin_R=(30, 0, 0), thigh_L=(24, 0, 0),
         shin_L=(22, 0, 0), cape=(22, 0, 0), cape_low=(14, 0, 0)),
], [(-150, 0, 0), (-92, 0, 0), (-98, 0, 0), None])
MAUL = ("maul_swing", "maul_back", "maul_slam", "maul_spin", "maul_drop")

SPEAR_JAB = 57000
SPEAR_THRUST = 58000
SPEAR_LEVEL = 59000
SPEAR_HOOK = 60000
SPEAR_RAKE = 61000
# Shepherd's Reach (kb/design/weapons.txt Shepherd's Reach moves), both hands on a long haft, the right
# one behind at the hip, the left ahead (SoM Randi's spear: a stab lies level through the hip, the
# wind up draws it back past the hand, the body stretches into the hit; SD3 Riesz: the wide two
# hand grip). The jab is arms and a short step; the thrust coils deep and throws the whole body
# out in a line; levelled, the arms stay locked while only the legs run; the crook comes down
# from over the shoulder onto a neck; the rake winds far back and hauls round at arm's length,
# the body turning through the facings; the heavies leave in a hop, knees tucked, the point still
# on the enemy, landing deep
SPEAR_PASS = 0.62
SPEAR_GRIP = dict(upperarm_R=(34, 0, 10), forearm_R=(-96, 0, 0), upperarm_L=(-46, 0, 22),
                  forearm_L=(-44, 0, 0))
SPEAR_AIR = dict(root=("loc", 0, 0.6, 0.6), spine=(20, -24, 0), head=(-6, 18, 0),
                 upperarm_R=(10, 0, 6), forearm_R=(-84, 0, 0), upperarm_L=(-60, 0, 24),
                 forearm_L=(-24, 0, 0), thigh_R=(-58, 0, 0), shin_R=(86, 0, 0),
                 thigh_L=(-34, 0, 0), shin_L=(64, 0, 0), cape=(-6, 8, 0), cape_low=(-8, 0, 0))
SPEAR_LAND = dict(SPEAR_GRIP, root=("loc", 0, 0.6, -1.4), spine=(24, -26, 0), head=(-8, 18, 0),
                  thigh_L=(-52, 0, 0), shin_L=(54, 0, 0), thigh_R=(30, 0, 0), shin_R=(46, 0, 0),
                  cape=(26, 12, 0), cape_low=(18, 0, 0))
ACTIONS["spear_jab"] = keyed(SPEAR_JAB, [
    dict(SPEAR_GRIP, root=("loc", 0, 0.8, -0.8), spine=(6, -36, 0), head=(0, 22, 0),
         upperarm_R=(52, 0, 10), thigh_L=(-28, 0, 0), shin_L=(26, 0, 0), thigh_R=(20, 0, 0),
         shin_R=(22, 0, 0), cape=(-2, 16, 0)),
    dict(root=("loc", 0, -1.7, -1.0), spine=(14, 24, 0), head=(-2, -12, 0),
         upperarm_R=(-58, 0, -16), forearm_R=(-24, 0, 0), upperarm_L=(-34, 0, 26),
         forearm_L=(-50, 0, 0), thigh_L=(-46, 0, 0), shin_L=(38, 0, 0), thigh_R=(36, 0, 0),
         shin_R=(12, 0, 0), cape=(20, 14, 0), cape_low=(12, 0, 0)),
    dict(root=("loc", 0, -1.9, -1.0), spine=(16, 28, 0), head=(-2, -14, 0),
         upperarm_R=(-64, 0, -16), forearm_R=(-14, 0, 0), upperarm_L=(-32, 0, 26),
         forearm_L=(-56, 0, 0), thigh_L=(-48, 0, 0), shin_L=(38, 0, 0), thigh_R=(38, 0, 0),
         shin_R=(10, 0, 0), cape=(26, 18, 0), cape_low=(18, 0, 0)),
    dict(SPEAR_GRIP, root=("loc", 0, -0.5, -0.6), spine=(8, -14, 0), head=(0, 8, 0),
         upperarm_R=(8, 0, 4), forearm_R=(-76, 0, 0), thigh_L=(-22, 0, 0), shin_L=(18, 0, 0),
         thigh_R=(14, 0, 0), shin_R=(12, 0, 0), cape=(6, 4, 0)),
])
ACTIONS["spear_thrust"] = keyed(SPEAR_THRUST, [
    dict(root=("loc", 0, 1.8, -0.8), spine=(12, -58, 0), head=(0, 36, 0),
         upperarm_R=(70, 0, 14), forearm_R=(-92, 0, 0), upperarm_L=(-60, 0, 30),
         forearm_L=(-14, 0, 0), thigh_L=(-40, 0, 0), shin_L=(46, 0, 0), thigh_R=(24, 0, 0),
         shin_R=(48, 0, 0), cape=(10, 28, 0), cape_low=(12, 0, 0)),
    dict(root=("loc", 0, -3.6, -0.7), spine=(28, 38, 0), head=(-12, -20, 0),
         upperarm_R=(-88, 0, -18), forearm_R=(0, 0, 0), upperarm_L=(-30, 0, 30),
         forearm_L=(-40, 0, 0), thigh_L=(-62, 0, 0), shin_L=(34, 0, 0), thigh_R=(66, 0, 0),
         shin_R=(0, 0, 0), cape=(34, 8, 0), cape_low=(22, 0, 0)),
    dict(root=("loc", 0, -3.4, -0.8), spine=(30, 42, 0), head=(-12, -22, 0),
         upperarm_R=(-84, 0, -18), forearm_R=(0, 0, 0), upperarm_L=(-24, 0, 30),
         forearm_L=(-48, 0, 0), thigh_L=(-60, 0, 0), shin_L=(36, 0, 0), thigh_R=(64, 0, 0),
         shin_R=(2, 0, 0), cape=(44, 10, 0), cape_low=(28, 0, 0)),
    dict(SPEAR_GRIP, root=("loc", 0, -1.2, -0.9), spine=(12, -8, 0), head=(0, 4, 0),
         upperarm_R=(0, 0, 4), forearm_R=(-70, 0, 0), thigh_L=(-34, 0, 0), shin_L=(30, 0, 0),
         thigh_R=(24, 0, 0), shin_R=(16, 0, 0), cape=(12, 2, 0), cape_low=(8, 0, 0)),
])


def spear_stride(i):
    run = run_pose(i % 3, "L" if i < 3 else "R")
    # the passing stride lifts the knee less: seen from the front it cut the thigh off the belt
    k = SPEAR_PASS if i % 3 == 1 else 0.86
    legs = {n.replace(".", "_"): tuple(k * d for d in run[n])
            for n in ("thigh.L", "thigh.R", "shin.L", "shin.R")}
    return dict(SPEAR_GRIP, **legs, root=("loc", 0, -0.6, run["root"][3] * 0.4 - 0.3),
                spine=(20, -28, 0), head=(-8, 20, 0), cape=(28 + 2 * (i % 3), 0, 0),
                cape_low=(12, 0, 0))


ACTIONS["spear_level"] = keyed(SPEAR_LEVEL, [
    dict(SPEAR_GRIP, root=("loc", 0, -0.2, -1.0), spine=(16, -28, 0), head=(-6, 20, 0),
         thigh_L=(-40, 0, 0), shin_L=(38, 0, 0), thigh_R=(28, 0, 0), shin_R=(26, 0, 0),
         cape=(4, 12, 0)),
] + [spear_stride(i) for i in range(6)])
ACTIONS["spear_hook"] = keyed(SPEAR_HOOK, [
    dict(root=("loc", 0, 1.0, 0.1), spine=(-18, -34, 4), head=(-2, 22, 0),
         upperarm_R=(-176, 0, 34), forearm_R=(-34, 0, 0), upperarm_L=(-132, 0, -14),
         forearm_L=(-58, 0, 0), thigh_L=(-26, 0, 0), shin_L=(16, 0, 0), thigh_R=(14, 0, 0),
         shin_R=(22, 0, 0), cape=(-14, 18, 0), cape_low=(-10, 0, 0)),
    dict(root=("loc", 0, -2.0, -0.7), spine=(28, 14, 0), head=(2, -8, 0),
         upperarm_R=(-78, 0, -34), forearm_R=(0, 0, 0), upperarm_L=(-62, 0, 40),
         forearm_L=(-12, 0, 0), thigh_L=(-56, 0, 0), shin_L=(48, 0, 0), thigh_R=(44, 0, 0),
         shin_R=(20, 0, 0), cape=(34, 14, 0), cape_low=(24, 0, 0)),
    dict(root=("loc", 0, -2.1, -0.8), spine=(32, 10, 0), head=(4, -4, 0),
         upperarm_R=(-62, 0, -34), forearm_R=(-2, 0, 0), upperarm_L=(-46, 0, 40),
         forearm_L=(-16, 0, 0), thigh_L=(-54, 0, 0), shin_L=(50, 0, 0), thigh_R=(44, 0, 0),
         shin_R=(24, 0, 0), cape=(44, 16, 0), cape_low=(30, 0, 0)),
    SPEAR_AIR,
    SPEAR_LAND,
])
ACTIONS["spear_rake"] = keyed(SPEAR_RAKE, [
    dict(root=("loc", 0, 0.8, -1.2), spine=(22, -70, 6), head=(0, 40, 0),
         upperarm_R=(44, 0, 34), forearm_R=(-8, 0, 0), upperarm_L=(-26, 0, 14),
         forearm_L=(-46, 0, 0), thigh_R=(34, 0, 0), shin_R=(34, 0, 0), thigh_L=(-42, 0, 0),
         shin_L=(50, 0, 0), cape=(16, 34, 0), cape_low=(12, 0, 0)),
    dict(root=("loc", 0, 0.2, -1.2), spine=(-4, 14, 0), head=(0, -8, 0),
         upperarm_R=(-78, 0, -30), forearm_R=(0, 0, 0), upperarm_L=(-70, 0, 44),
         forearm_L=(-12, 0, 0), thigh_R=(-46, 0, 0), shin_R=(50, 0, 0), thigh_L=(34, 0, 0),
         shin_L=(34, 0, 0), cape=(26, 12, 0), cape_low=(18, 0, 0)),
    SPEAR_AIR,
    SPEAR_LAND,
])
SPEAR = ("spear_jab", "spear_thrust", "spear_level", "spear_hook", "spear_rake")

# Glowy's boomerang throw (glowy-look): a sidearm throw from the hip, coiled low with the blade
# laid back (held through the wind up), the snap out with the hand open as it leaves, the arm
# across the body, settling; the catch: the spinning blade jolts the open hand back and the
# body rolls with its spin into a low guard
GLOWY_THROW = 62000
GLOWY_CATCH = 63000
ACTIONS["glowy_throw"] = keyed(GLOWY_THROW, [
    dict(root=("loc", 0, 1.2, -1.1), spine=(8, -55, 6), head=(-4, 38, 0),
         upperarm_R=(34, 0, 72), forearm_R=(-30, 0, 0), upperarm_L=(-72, 0, -10),
         forearm_L=(-10, 0, 0), thigh_L=(-34, 0, 0), shin_L=(34, 0, 0), thigh_R=(26, 0, 0),
         shin_R=(30, 0, 0), cape=(-4, 26, 0), cape_low=(-8, 0, 0)),
    dict(root=("loc", 0, -2.4, -1.2), spine=(16, 30, 0), head=(-6, -18, 0),
         upperarm_R=(-92, 0, 8), forearm_R=(0, 0, 0), upperarm_L=(20, 0, -30),
         forearm_L=(-20, 0, 0), thigh_L=(-56, 0, 0), shin_L=(40, 0, 0), thigh_R=(44, 0, 0),
         shin_R=(14, 0, 0), cape=(26, -14, 0), cape_low=(18, 0, 0)),
    dict(root=("loc", 0, -3.0, -1.4), spine=(30, 62, 0), head=(-14, -36, 0),
         upperarm_R=(-40, 0, -50), forearm_R=(-20, 0, 0), upperarm_L=(36, 0, -24),
         forearm_L=(-20, 0, 0), thigh_L=(-52, 0, 0), shin_L=(44, 0, 0), thigh_R=(50, 0, 0),
         shin_R=(70, 0, 0), cape=(36, -28, 0), cape_low=(26, 0, 0)),
    dict(root=("loc", 0, -1.4, -0.5), spine=(6, 18, 0), head=(-2, -10, 0),
         upperarm_R=(-22, 0, -6), forearm_R=(-36, 0, 0), thigh_L=(-22, 0, 0),
         shin_L=(20, 0, 0), thigh_R=(14, 0, 0), shin_R=(10, 0, 0), cape=(12, -6, 0),
         cape_low=(8, 0, 0)),
], [(0, 0, 180), None, None, None])
ACTIONS["glowy_catch"] = keyed(GLOWY_CATCH, [
    dict(root=("loc", 0, 0.5, -0.7), spine=(-10, -24, 0), head=(-6, 14, 0),
         upperarm_R=(-96, 0, 18), forearm_R=(-8, 0, 0), upperarm_L=(20, 0, -26),
         forearm_L=(-30, 0, 0), thigh_L=(10, 0, 0), shin_L=(14, 0, 0), thigh_R=(-22, 0, 0),
         shin_R=(16, 0, 0), cape=(-18, 14, 0), cape_low=(-12, 0, 0)),
    dict(root=("loc", 0, 0.2, -0.8), spine=(10, -40, 2), head=(-4, 26, 0),
         upperarm_R=(-20, 0, 24), forearm_R=(-64, 0, 0), upperarm_L=(-10, 0, -20),
         forearm_L=(-30, 0, 0), thigh_L=(-26, 0, 0), shin_L=(30, 0, 0), thigh_R=(24, 0, 0),
         shin_R=(28, 0, 0), cape=(-6, 20, 0), cape_low=(-8, 0, 0)),
], [(-150, 0, 0), (60, 0, 0)])
GLOWY = ("glowy_throw", "glowy_catch")

# a pose seen in a mirror: left and right bones swap, turns about y and z and sideways moves
# flip; the chain's left facing is the right one mirrored, so the chain hand is the near one
# there too and stays where the game mirrors the right facing's grips (the user 2026-12-10:
# the left facing showed the free sleeve where the chain did not start)
def mirrored(action):
    def side(name):
        if name in ("blade", "blade.L"):
            return {"blade": "blade.L", "blade.L": "blade"}[name]
        return name[:-2] + {".L": ".R", ".R": ".L"}[name[-2:]] if name[-2:] in (".L", ".R") \
            else name

    def flip(value):
        if value[0] == "loc":
            return ("loc", -value[1], value[2], value[3])
        return (value[0], -value[1], -value[2])

    return [(t, {side(k): flip(v) for k, v in p.items()}) for t, p in action]


for arc in ("chain_lash", "chain_back", "chain_whirl", "chain_cast", "chain_slam") + SHEARS + MAUL \
        + SPEAR + GLOWY:
    ACTIONS[f"{arc}_left"] = [(t + 500, p) for t, p in mirrored(ACTIONS[arc])]

OWN_FRAMES = {"turn": 5, "spin": 1, "spear_level": 7, "spear_hook": 5, "glowy_catch": 2}
LEGS = ("root", "thigh.L", "thigh.R", "shin.L", "shin.R", "cape", "cape_low")


# a facing's own arms (its blade path in depth) on the side action's legs, root and cape
def legs_of(side, arms, at):
    return [(at + t - arms[0][0], {**a, **{k: s[k] for k in LEGS}})
            for (t, a), (_, s) in zip(arms, ACTIONS[side])]


for f, k in (("down", 100), ("up", 200)):
    ACTIONS[f"back_cut_{f}"] = legs_of("back_cut", ACTIONS[f"back_{f}"], BACK_CUT + k)
    ACTIONS[f"long_lunge_{f}"] = legs_of("long_lunge", ACTIONS[f"thrust_{f}"],
                                         LONG_LUNGE + k)

FACINGS = ["down", "up", "right", "left"]
HEAD = [n for n, b, *_ in PARTS if b == "head"]
SHOTS = []
for f in FACINGS:
    SHOTS.append((f"idle_{f}", "idle", f, [IDLE, IDLE + 40], HEAD))
    SHOTS.append((f"walk_{f}", "walk", f, [WALK + 8 * i for i in range(6)], HEAD))
    SHOTS.append((f"run_{f}", "run", f, [RUN + run_frame * i for i in range(6)], HEAD))
    SHOTS.append((f"hurt_{f}", "hurt", f, [HURT], HEAD))
    SHOTS.append((f"lift_{f}", "lift", f, [LIFT, LIFT + 10], HEAD))
    SHOTS.append((f"carry_{f}", "carry", f, [CARRY + 8 * i for i in range(6)], HEAD))
    SHOTS.append((f"throw_{f}", "throw", f, [THROW, THROW + 10], HEAD))
    for arc in ("swing", "back", "chop", "thrust", "sweep", "stab", "back_cut", "turn",
                "long_lunge", "held", "cleave", "broad_sweep", "reap", "back_reap", "hook",
                "dash", "spin", "shiv", "shiv_low", "rip_back", "twist", "drag", "plunge",
                "clinch", "hamstring", "shiv_rise", "shiv_run", "shove_stab", "chain_lash",
                "chain_back", "chain_whirl", "chain_cast", "chain_slam") + SHEARS \
            + MAUL + SPEAR + GLOWY:
        act = f"{arc}_{f}" if f"{arc}_{f}" in ACTIONS else arc
        at = ACTIONS[act][0][0]
        n = OWN_FRAMES.get(arc, 4)
        SHOTS.append((f"{arc}_{f}", act, f, [at + 10 * i for i in range(n)], HEAD))

SHOTS.append(("morph_down0", "hunch", "down", [MORPH], HEAD))
SHOTS.append(("morph_down1", "hunch", "down", [MORPH + 10], HEAD))

MARKS = {"hand": "blade", "hand_l": "blade.L", "neck": ("head", "hair")}
