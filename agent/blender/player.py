# the player: a traveler with a red hooded cape, boots and a satchel strap (kb/design.md),
# chibi proportions of the 16x32 sprite: a 10 px head with big messy hair, an 8 px caped
# body, short legs. units are art px, z up, facing -y; the character's left is +x.
# built and exported by agent/blender/export.py, rasterized by `px raster`.

CELL = (16, 32)
GROUND = (8.0, 30.0)
TILT = 0.25


def mirror(p):
    return (-p[0], p[1], p[2])


BONES = [
    ("root", None, (0, 0, 0), (0, 0, 1)),
    # the body turns and rolls about its middle (a tuck ball's center)
    ("pivot", "root", (0, 0, 4.6), (0, 0, 5.6)),
    ("hips", "pivot", (0, 0, 2.6), (0, 0, 4.0)),
    ("spine", "hips", (0, 0, 4.0), (0, 0, 9.4)),
    ("neck", "spine", (0, 0, 9.4), (0, 0, 10.4)),
    # scales the head (squash), apart from the neck's turn
    ("squash", "neck", (0, 0, 10.4), (0, 0, 11.0)),
    ("head", "squash", (0, 0, 10.4), (0, 0, 16.0)),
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
# the sword's grip: its head sits in the right hand, it points along the blade
BONES.append(("blade", "hand.R", (-4.4, -0.5, 4.4), (-4.4, -4.5, 4.4)))

PARTS = []


# proxy shading centers (see export.py): the hair, the cape and the body each shade as one
HAIR = (0, 0.8, 15.4)
CAPE = (0, 2.6, 6.4)
BODY = (0, -0.6, 6.0)


def part(name, bone, shape, size, at, mat, rot=(0, 0, 0), shade=None):
    PARTS.append((name, bone, shape, size, at, rot, mat, shade))


# a part on both sides: on the sided bones if the bone has sides, else both on `bone`
def pair(name, bone, shape, size, at, mat, rot=(0, 0, 0), shade=None):
    sided = any(b[0] == f"{bone}.L" for b in BONES)
    left, right = (f"{bone}.L", f"{bone}.R") if sided else (bone, bone)
    flipped = None if shade is None else mirror(shade)
    part(f"{name}.L", left, shape, size, at, mat, rot, shade)
    part(f"{name}.R", right, shape, size, mirror(at), mat, (rot[0], -rot[1], -rot[2]), flipped)


# legs and boots
pair("leg", "shin", "cylinder", (0.95, 0.95, 1.0), (1.5, 0, 1.5), "trousers")
pair("boot", "foot", "sphere", (1.15, 1.55, 0.8), (1.5, -0.45, 0.65), "boots")
# body: tunic, the satchel strap across the chest, the satchel at the left hip
part("torso", "spine", "sphere", (3.1, 2.2, 3.5), (0, 0, 6.3), "tunic", shade=BODY)
part("belt", "spine", "cylinder", (3.2, 2.2, 0.35), (0, 0, 4.2), "strap")
part("strap", "spine", "box", (0.45, 0.35, 3.6), (0.3, -2.15, 6.5), "strap", (0, 38, 0))
part("satchel", "hips", "box", (1.3, 1.0, 1.1), (3.5, -0.9, 3.6), "strap")
# arms: sleeves and hands
pair("upperarm", "upperarm", "sphere", (0.95, 0.95, 1.4), (3.8, 0, 7.6), "tunic", shade=BODY)
pair("forearm", "forearm", "sphere", (0.85, 0.85, 1.2), (4.0, -0.15, 5.8), "tunic", shade=BODY)
pair("hand", "hand", "sphere", (0.85, 0.85, 0.85), (4.1, -0.45, 4.4), "skin")
# the cape: an open a-line shell behind the body (narrow at the shoulders, flared at the
# hem; its dark inside shows past the body), a short mantle over the shoulders, a hood
# rolled at the neck
part("cape_back", "cape", "halfcone", (6.6, 3.0, 3.4), (0, 0.4, 6.2), "cape", shade=CAPE)
part("cape_hem", "cape_low", "halfcone", (6.9, 3.2, 1.2), (0, 0.6, 2.7), "cape", shade=CAPE)
part("mantle", "spine", "sphere", (4.5, 2.4, 1.4), (0, 0.8, 9.3), "cape", shade=CAPE)
part("hood", "neck", "sphere", (3.6, 2.0, 1.7), (0, 2.4, 10.5), "cape", shade=CAPE)
# while tumbling the cape wraps the tuck into a ball (an open shell breaks up edge on)
part("cape_ball", "pivot", "sphere", (4.5, 4.5, 4.5), (0, 0, 4.6), "cape")
# the tight tuck (roll_c): the cape bundled at the back of the neck, under the drawn head
part("cape_wrap", "spine", "sphere", (3.8, 3.8, 3.8), (0, 1.4, 7.8), "cape", shade=CAPE)
# head, hair: a cap, the back, sideburns, spiky tufts
part("head", "head", "sphere", (4.5, 4.1, 4.3), (0, 0, 14.4), "skin")
part("hair", "head", "sphere", (4.9, 4.4, 2.9), (0, 0.7, 17.5), "hair", shade=HAIR)
part("hair_back", "head", "sphere", (4.7, 2.6, 4.2), (0, 2.2, 14.8), "hair", shade=HAIR)
pair("sideburn", "head", "sphere", (0.7, 1.1, 1.8), (4.2, -0.4, 14.6), "hair", shade=HAIR)
# spikes that break the outline: a fringe over the forehead pointing down and out, a crown
# up and out, sides, the back
SPIKES = [
    # x, y, z, rx, ry, radius, length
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
# face: eye whites, pupils toward the middle, brows; lids show instead when hurt
pair("eye_white", "head", "sphere", (0.55, 0.3, 0.9), (2.2, -3.85, 13.6), "eye_white")
pair("pupil", "head", "sphere", (0.5, 0.3, 0.9), (1.25, -4.15, 13.6), "pupil")
pair("lid", "head", "box", (1.0, 0.3, 0.25), (1.6, -4.25, 13.4), "pupil")

EYES_OPEN = ["lid.L", "lid.R"]
EYES_SHUT = ["eye_white.L", "eye_white.R", "pupil.L", "pupil.R"]

# actions: keyed poses on their own stretch of the timeline (1 tick = 1 frame at 60 fps)
REST = {
    b: (0, 0, 0) for b, *_ in BONES
}
REST["root"] = ("loc", 0, 0, 0)
REST["squash"] = ("scale", 1.0)


def pose(**bones):
    p = dict(REST)
    for k, v in bones.items():
        p[k.replace("_L", ".L").replace("_R", ".R")] = v
    return p


IDLE = 0
WALK = 1000
ROLL = 2000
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
# roll candidates (review 2026-12-02-roll): a shoulder dive roll, a low dash, a tight tuck
ROLL_A = 16000
ROLL_B = 17000
ROLL_C = 18000

walk_cycle = 48
step = walk_cycle // 2


def walk_pose(t, lead):
    # contact (t 0), down (t 1/3), passing up (t 2/3) for the leg `lead` forward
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


# back: root shift back (+) or forward (-) against the head's turn about the ball
def tuck(spin, lift, back=0):
    return pose(
        root=("loc", 0, back, lift),
        pivot=(spin, 0, 0),
        spine=(55, 0, 0),
        # squash: the big head shrinks into the ball while it tumbles
        squash=("scale", 0.5),
        head=(70, 0, 0),
        thigh_L=(-120, 0, 0),
        thigh_R=(-120, 0, 0),
        shin_L=(130, 0, 0),
        shin_R=(130, 0, 0),
        upperarm_L=(-70, 0, -10),
        upperarm_R=(-70, 0, 10),
        forearm_L=(-60, 0, 0),
        forearm_R=(-60, 0, 0),
        cape=(-30, 0, 0),
        cape_low=(-30, 0, 0),
    )


# facing specific attacks: seen from the front or behind the side swings run mostly in
# depth, so these carry the hand across the screen. HIGH: out at the right shoulder; LOW:
# across at the left hip, the body turned through. blade keys only set the overlay's
# angle (px bladespec), the swing's blades are drawn specs (agent/art/<weapon>_<facing>.txt)
HIGH = dict(spine=(-6, -20, 4), upperarm_R=(10, 0, 140), forearm_R=(30, 0, 0))
LOW = dict(spine=(16, 50, -14), upperarm_R=(-60, 0, -60))


def keyed(at, frames, blades=None):
    blades = blades or [None] * len(frames)
    return [(at + 10 * i, pose(**f, **({"blade": b} if b else {})))
            for i, (f, b) in enumerate(zip(frames, blades))]


# wind up HIGH, slash through `mid`, follow through LOW, recover
def front_swing(at, mid):
    return keyed(at, [
        dict(HIGH, root=("loc", 0, 0, -0.6), upperarm_L=(20, 0, -10), thigh_R=(16, 0, 0),
             thigh_L=(-14, 0, 0), shin_L=(20, 0, 0), cape=(-6, 12, 0)),
        dict(mid, root=("loc", 0, 0, -0.3), upperarm_L=(30, 0, -20), thigh_R=(-34, 0, 0),
             thigh_L=(26, 0, 0), shin_L=(18, 0, 0), cape=(14, -12, 0), cape_low=(10, 0, 0)),
        dict(LOW, root=("loc", 0.6, 0, -0.5), upperarm_L=(36, 0, -20), thigh_R=(-30, 0, 0),
             thigh_L=(24, 0, 0), shin_L=(16, 0, 0), cape=(18, -16, 0), cape_low=(14, 0, 0)),
        dict(spine=(6, 16, 0), upperarm_R=(-30, 0, -20), forearm_R=(-30, 0, 0),
             thigh_R=(-10, 0, 0), thigh_L=(8, 0, 0), cape=(6, 0, 0)),
    ])


# the backhand: the swing's path reversed, LOW rising through `mid` to HIGH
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


# the thrust: the hand drawn back (`back`), a lunge driving it out (`stab`), the arm
# pulling back out of the lunge (`pull`), the blade aimed at the target the whole way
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
    # a tuck ball: crouch, curl and roll a full turn over 27 ticks, open up
    "roll": [
        (ROLL, pose(root=("loc", 0, 0, -0.8), spine=(25, 0, 0), thigh_L=(-40, 0, 0),
                    thigh_R=(-40, 0, 0), shin_L=(70, 0, 0), shin_R=(70, 0, 0),
                    upperarm_L=(-30, 0, 0), upperarm_R=(-30, 0, 0))),
        (ROLL + 3, tuck(30, 1.2)),
        (ROLL + 9, tuck(140, 2.0)),
        (ROLL + 15, tuck(240, 1.8)),
        (ROLL + 21, tuck(330, 1.2)),
        (ROLL + 24, pose(pivot=(360, 0, 0), root=("loc", 0, 0, -0.6), spine=(20, 0, 0),
                         thigh_L=(-30, 0, 0), thigh_R=(-30, 0, 0), shin_L=(50, 0, 0),
                         shin_R=(50, 0, 0))),
        (ROLL + 27, pose(pivot=(360, 0, 0))),
    ],
    # candidate a: launch crouch, a long dive head first with the arms reaching, over the
    # shoulder upside down, a deep landing crouch, rising
    "roll_a": [
        (ROLL_A, pose(root=("loc", 0, 0, -0.2), spine=(30, 0, 0), thigh_L=(-50, 0, 0),
                      shin_L=(70, 0, 0), thigh_R=(-20, 0, 0), shin_R=(60, 0, 0),
                      upperarm_L=(-40, 0, 0), upperarm_R=(-40, 0, 0), forearm_L=(-20, 0, 0),
                      forearm_R=(-20, 0, 0), cape=(8, 0, 0), cape_low=(0, 0, 0))),
        (ROLL_A + 3, pose(root=("loc", 0, -1.0, 7.0), pivot=(70, 0, 0), spine=(10, 0, 0),
                          upperarm_L=(-160, 0, 0), upperarm_R=(-160, 0, 0),
                          forearm_L=(-10, 0, 0), forearm_R=(-10, 0, 0), thigh_L=(20, 0, 0),
                          thigh_R=(10, 0, 0), shin_L=(20, 0, 0), shin_R=(30, 0, 0),
                          cape=(20, 0, 0), cape_low=(15, 0, 0))),
        (ROLL_A + 9, pose(root=("loc", 0, 0, 7.2), pivot=(200, 0, 0), spine=(55, 0, 0),
                          thigh_L=(-110, 0, 0), thigh_R=(-110, 0, 0), shin_L=(120, 0, 0),
                          shin_R=(120, 0, 0), upperarm_L=(-70, 0, -10),
                          upperarm_R=(-70, 0, 10), forearm_L=(-60, 0, 0),
                          forearm_R=(-60, 0, 0), cape=(-20, 0, 0), cape_low=(-20, 0, 0))),
        (ROLL_A + 15, pose(root=("loc", 0, 0, -1.0), pivot=(330, 0, 0), spine=(40, 0, 0),
                           thigh_L=(-80, 0, 0), thigh_R=(-60, 0, 0), shin_L=(100, 0, 0),
                           shin_R=(110, 0, 0), upperarm_L=(-30, 0, -20),
                           upperarm_R=(-30, 0, 20), cape=(30, 0, 0), cape_low=(20, 0, 0))),
        (ROLL_A + 21, pose(root=("loc", 0, 0, -0.6), spine=(15, 0, 0), thigh_L=(-30, 0, 0),
                           thigh_R=(-20, 0, 0), shin_L=(45, 0, 0), shin_R=(40, 0, 0),
                           upperarm_L=(-10, 0, -10), upperarm_R=(-10, 0, 10),
                           cape=(6, 0, 0), cape_low=(0, 0, 0))),
    ],
    # candidate b: push off, a low dash leaning in with the cape streaming, a skid on the
    # front heel, recover; upright all the way (the drawn head on every frame)
    "roll_b": [
        (ROLL_B, pose(root=("loc", 0, 0, -0.3), spine=(35, 0, 0), thigh_L=(-40, 0, 0),
                      shin_L=(60, 0, 0), thigh_R=(30, 0, 0), shin_R=(40, 0, 0),
                      upperarm_L=(20, 0, -10), upperarm_R=(20, 0, 10), cape=(20, 0, 0),
                      cape_low=(10, 0, 0))),
        (ROLL_B + 3, pose(root=("loc", 0, -1.0, -0.6), spine=(60, 0, 0), thigh_L=(-70, 0, 0),
                          shin_L=(80, 0, 0), thigh_R=(75, 0, 0), shin_R=(10, 0, 0),
                          upperarm_L=(45, 0, -20), upperarm_R=(45, 0, 20),
                          forearm_L=(-20, 0, 0), forearm_R=(-20, 0, 0), cape=(25, 0, 0),
                          cape_low=(25, 0, 0))),
        (ROLL_B + 12, pose(root=("loc", 0, 0, -0.4), spine=(-20, 0, 0), thigh_L=(-70, 0, 0),
                           shin_L=(0, 0, 0), thigh_R=(0, 0, 0), shin_R=(100, 0, 0),
                           upperarm_L=(-50, 0, -20), upperarm_R=(-30, 0, 20),
                           forearm_L=(-30, 0, 0), forearm_R=(-30, 0, 0), cape=(-20, 0, 0),
                           cape_low=(-15, 0, 0))),
        (ROLL_B + 21, pose(root=("loc", 0, 0, -0.3), spine=(12, 0, 0), thigh_L=(-20, 0, 0),
                           thigh_R=(10, 0, 0), shin_L=(30, 0, 0), shin_R=(30, 0, 0),
                           upperarm_L=(-10, 0, 0), upperarm_R=(-10, 0, 0), cape=(12, 0, 0),
                           cape_low=(8, 0, 0))),
    ],
    # candidate c: a crouch, three quarter turns of a tight tuck, a crouch rising
    "roll_c": [
        (ROLL_C, pose(root=("loc", 0, 0, -0.7), spine=(35, 0, 0), thigh_L=(-50, 0, 0),
                      thigh_R=(-50, 0, 0), shin_L=(80, 0, 0), shin_R=(80, 0, 0),
                      upperarm_L=(-40, 0, 0), upperarm_R=(-40, 0, 0), cape=(10, 0, 0))),
        (ROLL_C + 3, tuck(90, 6.0, 1.25)),
        (ROLL_C + 9, tuck(180, 8.0, -2.2)),
        (ROLL_C + 15, tuck(270, 0.6, -1.25)),
        (ROLL_C + 21, pose(pivot=(360, 0, 0), root=("loc", 0, 0, -0.8), spine=(25, 0, 0),
                           thigh_L=(-40, 0, 0), thigh_R=(-40, 0, 0), shin_L=(60, 0, 0),
                           shin_R=(60, 0, 0), cape=(10, 0, 0))),
    ],
    # the right hand swing: wind up, slash, follow through, recover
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
    # the backhand (light 2, the roll attack): from low on the left, rising across to high
    # on the right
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
    # the overhead chop (light 3, heavy, charge, charged): the blade up over the head,
    # down in front with a stride, through low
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
    # the thrust (the sprint attack, the riposte, casts): the arm drawn back, a lunging
    # stab with the arm straight out, the arm pulling back out of the lunge, recover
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
    # the change begins: hunched, arms out and clawing, the cape flaring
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

FACINGS = ["down", "up", "right", "left"]
# the head is a drawn sprite per facing (agent/art/player/head_*.txt) pasted at the neck
# mark: at 10 px a face is an icon 3d cannot draw; the roll keeps the 3d head (it turns)
HEAD = [n for n, b, *_ in PARTS if b == "head"] + ["cape_ball", "cape_wrap"]
# tumbling shows a red ball with hair spikes and boots turning in it; the rest is inside
TUMBLE_SHOWS = ("cape_ball", "hair", "hair_back", "spike", "sideburn", "boot", "leg")
TUMBLE = [n for n, *_ in PARTS if not n.startswith(TUMBLE_SHOWS)]
# the tight tuck (roll_c): the drawn head turned on, the cape a ball, limbs as they are
BALL = [n for n in HEAD if n != "cape_wrap"] + ["cape_back", "cape_hem", "mantle", "hood"]
SHOTS = []
for f in FACINGS:
    SHOTS.append((f"idle_{f}", "idle", f, [IDLE, IDLE + 40], HEAD))
    SHOTS.append((f"walk_{f}", "walk", f, [WALK + 8 * i for i in range(6)], HEAD))
    # upright at both ends: the drawn head (pasted); tumbling: the 3d head turns with it
    roll_hidden = [HEAD] + [TUMBLE] * 7 + [HEAD]
    SHOTS.append((f"roll_{f}", "roll", f, [ROLL + 3 * i for i in range(9)], roll_hidden))
    SHOTS.append((f"hurt_{f}", "hurt", f, [HURT], HEAD))
    for c in "abc":
        keys = [t for t, _ in ACTIONS[f"roll_{c}"]]
        hidden = [HEAD, BALL, BALL, BALL, HEAD] if c == "c" else HEAD
        SHOTS.append((f"roll_{c}_{f}", f"roll_{c}", f, keys, hidden))
    for arc in ("swing", "back", "chop", "thrust"):
        act = f"{arc}_{f}" if f"{arc}_{f}" in ACTIONS else arc
        at = ACTIONS[act][0][0]
        SHOTS.append((f"{arc}_{f}", act, f, [at + 10 * i for i in range(4)], HEAD))

# one shot per frame: each goes centred into its own 32 px cell of the wolf's change
SHOTS.append(("morph_down0", "hunch", "down", [MORPH], HEAD))
SHOTS.append(("morph_down1", "hunch", "down", [MORPH + 10], HEAD))

# the neck mark (where the drawn head goes) only on frames without the 3d head
MARKS = {"hand": "blade", "neck": ("head", "hair")}
