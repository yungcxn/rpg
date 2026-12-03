# the collie (kb/enemy-concepts.txt 3.5, the drover; it leads the grazer herd): a low long
# herding machine, black with sand patches, a whip aerial for a tail, a nudge bar snout, one
# lamp (warm calm, hot before the nip, dark when open). COLLIE=a|b picks a look concept:
# a, the rough collie: a high head on a long snout, flap ears, a sand ruff, the lamp on its
# brow; b, the drover rover: a low stalking chassis, a wedge head behind a sand bull bar,
# antenna ears, a sand saddle, the lamp a beacon on its shoulders. about 24x16, exported in a
# 48x36 cell (the crouch facing down reaches 5 px under the feet). units are art px, z up,
# facing -y. export.py builds it, `px raster` puts it.

import math
import os

LOOK = os.environ.get("COLLIE", "a")
LOOKS = {
    "a": dict(zb=7.0, body=(4.4, 6.0, 2.4), neck=(0.0, -5.0, 1.0, -7.2, 4.0), leg_x=3.1,
              tail=(6.2, 0.8), aerial=(3.2, 3.2, 3.2)),
    "b": dict(zb=5.4, body=(4.6, 6.6, 2.0), neck=(0.0, -5.6, 0.4, -7.0, 1.4), leg_x=3.4,
              tail=(6.6, 0.4), aerial=(3.4, 3.4, 3.4)),
}
L = LOOKS[LOOK]
ZB = L["zb"]

CELL = (48, 36)
GROUND = (24.0, 30.0)
# a high view, near the ground's 0.5: from the front and back the long back shows behind
# the head, so it reads as a four legged runner, not an upright figure
TILT = 0.42


def add(*vs):
    return tuple(sum(v[i] for v in vs) for i in range(3))


_, NY0, NZ0, NY1, NZ1 = L["neck"]
NECK_A = (0, NY0, ZB + NZ0)
NECK_B = (0, NY1, ZB + NZ1)
HEAD = add(NECK_B, (0, -0.4, 0.4))
TY, TZ = L["tail"]
T0 = (0, TY, ZB + TZ)
# the whip: one straight rod leaning back, three links so it can flex
T1 = add(T0, (0, 0.9, L["aerial"][0]))
T2 = add(T1, (0, 0.9, L["aerial"][1]))
T3 = add(T2, (0, 0.9, L["aerial"][2]))
BONES = [
    ("root", None, (0, 0, 0), (0, 0, 1)),
    # lift moves the body (bob, crouch, dart); pivot pitches it: rx + noses down
    ("lift", "root", (0, 0, ZB), (0, 0, ZB + 1)),
    ("pivot", "lift", (0, 0, ZB), (0, 0, ZB + 1)),
    ("neck", "pivot", NECK_A, NECK_B),
    ("head", "neck", HEAD, add(HEAD, (0, 0, 1.2))),
    # the aerial: three links up from the rump; rx - lays it back, rz swings it aside
    ("tail1", "pivot", T0, T1),
    ("tail2", "tail1", T1, T2),
    ("tail3", "tail2", T2, T3),
]
LX = L["leg_x"]
LEGS = {
    # front: shoulder, elbow under it, paw; hind: hip, stifle forward, paw back under it
    "fl": ((LX, -3.6, ZB - 0.6), (LX + 0.2, -3.4, ZB * 0.45), (LX + 0.5, -4.0, 0.5)),
    "fr": ((-LX, -3.6, ZB - 0.6), (-LX - 0.2, -3.4, ZB * 0.45), (-LX - 0.5, -4.0, 0.5)),
    "bl": ((LX + 0.4, 4.0, ZB - 0.6), (LX + 0.7, 2.9, ZB * 0.5), (LX + 1.0, 4.6, 0.5)),
    "br": ((-LX - 0.4, 4.0, ZB - 0.6), (-LX - 0.7, 2.9, ZB * 0.5), (-LX - 1.0, 4.6, 0.5)),
}
for leg, (hip, knee, paw) in LEGS.items():
    BONES += [(f"thigh.{leg}", "pivot", hip, knee), (f"shin.{leg}", f"thigh.{leg}", knee, paw)]

BODY = (0, 0.4, ZB + 0.4)
PARTS = []


def part(name, bone, shape, size, at, mat, rot=(0, 0, 0), shade=None):
    PARTS.append((name, bone, shape, size, at, rot, mat, shade))


# a cylinder, cone or sphere from a to b (a cone's point at b), radii across it
def segment(name, bone, shape, radius, a, b, mat, across=None, shade=None):
    d = [b[i] - a[i] for i in range(3)]
    n = math.sqrt(sum(v * v for v in d))
    rx = math.degrees(math.asin(-d[1] / n))
    ry = math.degrees(math.atan2(d[0], d[2]))
    mid = tuple((a[i] + b[i]) / 2 for i in range(3))
    w, h = across or (radius, radius)
    part(name, bone, shape, (w, h, n / 2), mid, mat, (rx, ry, 0), shade)


COAT, PATCH = "collie_coat", "collie_patch"
bx, by, bz = L["body"]
hx, hy, hz = HEAD
if LOOK == "a":
    # a deep chest, a tucked waist, the rump; the sand ruff round the neck and chest
    part("chest", "pivot", "sphere", (bx, by * 0.55, bz * 1.1), (0, -2.4, ZB + 0.2), COAT,
         shade=BODY)
    part("rump", "pivot", "sphere", (bx * 1.08, by * 0.5, bz * 0.95), (0, 3.0, ZB + 0.3), COAT,
         shade=BODY)
    part("ruff", "neck", "sphere", (4.4, 1.8, 2.6), (0, -5.0, ZB + 0.8), PATCH,
         shade=(0, -4.0, ZB + 0.6))
    segment("neck", "neck", "cylinder", 1.1, NECK_A, NECK_B, COAT)
    # the head: a skull, a long tapering snout, the sand nudge bar across its tip
    part("skull", "head", "sphere", (2.4, 1.9, 1.6), (0, hy, hz + 0.2), COAT, shade=HEAD)
    segment("snout", "head", "cone", 1.0, (0, hy - 0.8, hz - 0.1), (0, hy - 5.4, hz - 0.9), COAT)
    part("bar", "head", "box", (1.2, 0.35, 0.45), (0, hy - 4.4, hz - 1.0), PATCH)
    # tipped ears: low flaps folded forward (spikes read as a cat's)
    for side, sx in (("L", 1), ("R", -1)):
        part(f"ear.{side}", "head", "sphere", (0.6, 0.5, 0.9), (1.2 * sx, hy - 0.2, hz + 1.6),
             COAT, (30, 20 * sx, 0))
    lamp_at, lamp_r = (0, hy - 1.2, hz + 1.2), (0.85, 0.7, 0.75)
else:
    # a low capsule chassis, a sand saddle on its back, a sand chest plate
    part("chassis", "pivot", "sphere", (bx, by, bz), (0, 0.4, ZB + 0.2), COAT, shade=BODY)
    part("saddle", "pivot", "sphere", (bx * 0.75, by * 0.42, 0.7), (0, 1.6, ZB + 1.75),
         PATCH, shade=BODY)
    part("chest", "pivot", "sphere", (bx * 0.8, 1.2, bz * 0.85), (0, -5.4, ZB - 0.2), PATCH,
         shade=BODY)
    # the wedge head held low, the bull bar: a sand cross bar on two posts before the snout
    part("skull", "head", "sphere", (2.5, 1.9, 1.5), (0, hy, hz), COAT, shade=HEAD)
    segment("snout", "head", "cone", 1.4, (0, hy - 0.6, hz - 0.1), (0, hy - 4.2, hz - 0.7), COAT,
            across=(1.5, 1.1))
    segment("bar", "head", "cylinder", 0.45, (2.1, hy - 4.0, hz - 1.0), (-2.1, hy - 4.0, hz - 1.0),
            PATCH)
    for side, sx in (("L", 1), ("R", -1)):
        segment(f"post.{side}", "head", "cylinder", 0.35, (1.6 * sx, hy - 2.6, hz - 0.4),
                (1.6 * sx, hy - 4.0, hz - 1.0), PATCH)
        segment(f"ear.{side}", "head", "cylinder", 0.3, (0.9 * sx, hy + 0.4, hz + 1.0),
                (1.4 * sx, hy + 1.6, hz + 2.6), "aerial")
    # the beacon on its shoulders: a dark base, the lamp on it
    part("beacon", "pivot", "cylinder", (0.9, 0.9, 0.5), (0, -2.6, ZB + bz + 0.2), "iron")
    lamp_at, lamp_r = (0, -2.6, ZB + bz + 1.1), (0.95, 0.95, 0.9)
lamp_bone = "head" if LOOK == "a" else "pivot"
for lamp in ("lamp", "lamp_hot", "lamp_off", "lamp_snow"):
    part(lamp, lamp_bone, "sphere", lamp_r, lamp_at, lamp)
# legs: thin coat thighs and shins, sand paws
for leg, (hip, knee, paw) in LEGS.items():
    segment(f"thigh.{leg}", f"thigh.{leg}", "cylinder", 0.75 + 0.2 * (leg[0] == "b"), hip, knee,
            COAT)
    segment(f"shin.{leg}", f"shin.{leg}", "cylinder", 0.5, knee, paw, COAT)
    part(f"paw.{leg}", f"shin.{leg}", "sphere", (0.6, 0.85, 0.5), add(paw, (0, -0.3, 0)), PATCH)
# the whip aerial and its sand tip (b: a flag)
for i, (a, b) in enumerate(((T0, T1), (T1, T2), (T2, T3)), 1):
    segment(f"tail{i}", f"tail{i}", "cylinder", 0.3, a, b, "aerial")
if LOOK == "a":
    part("tip", "tail3", "sphere", (0.7, 0.7, 0.7), T3, PATCH)
else:
    part("flag", "tail3", "box", (0.25, 1.2, 0.8), add(T3, (0, 1.1, -0.7)), PATCH)

LAMPS = ("lamp", "lamp_hot", "lamp_off", "lamp_snow")
WARM, HOT, DARK, SNOW = ([x for x in LAMPS if x != keep] for keep in LAMPS)

REST = {b: (0, 0, 0) for b, *_ in BONES}
REST["root"] = ("loc", 0, 0, 0)
REST["lift"] = ("loc", 0, 0, 0)
# a's head hangs a little: from the front the snout shows as a wedge down the face
if LOOK == "a":
    REST["head"] = (18, 0, 0)


def pose(**bones):
    p = dict(REST)
    for k, v in bones.items():
        p[k.replace("_f", ".f").replace("_b", ".b")] = v
    return p


def trot(a, b, bob, swing):
    # diagonal pairs: front left with back right (a), front right with back left (b); thigh
    # rx + swings a leg back; the aerial lags the bob and swings
    return pose(
        lift=("loc", 0, 0, bob),
        thigh_fl=(-a, 0, 0), thigh_br=(-a, 0, 0), thigh_fr=(-b, 0, 0), thigh_bl=(-b, 0, 0),
        shin_fl=(max(a, 0) * 0.9, 0, 0), shin_fr=(max(b, 0) * 0.9, 0, 0),
        shin_bl=(-max(-b, 0) * 0.6, 0, 0), shin_br=(-max(-a, 0) * 0.6, 0, 0),
        neck=(-4 if bob > 0 else 4, 0, 0),
        tail1=(-10 + (6 if bob > 0 else -6), 0, swing), tail2=(-8, 0, swing),
        tail3=(-6, 0, swing),
    )


TROT, NIP, WHISTLE = 0, 100, 200
CROUCH = pose(
    lift=("loc", 0, 1.0, -2.0), pivot=(8, 0, 0), neck=(38, 0, 0), head=(-26, 0, 0),
    thigh_fl=(-40, 0, 0), shin_fl=(70, 0, 0), thigh_fr=(-40, 0, 0), shin_fr=(70, 0, 0),
    thigh_bl=(-30, 0, 0), shin_bl=(-10, 0, 0), thigh_br=(-30, 0, 0), shin_br=(-10, 0, 0),
    tail1=(-55, 0, 0), tail2=(-20, 0, 0), tail3=(-10, 0, 0),
)
SHIVER = dict(CROUCH)
SHIVER.update(lift=("loc", 0, 1.3, -2.1), tail1=(-55, 0, 8), tail2=(-20, 0, -10))

ACTIONS = {
    "trot": [
        (TROT, trot(30, -30, 0.0, 4)),
        (TROT + 6, trot(0, 0, 0.7, 0)),
        (TROT + 12, trot(-30, 30, 0.0, -4)),
        (TROT + 18, trot(0, 0, 0.7, 0)),
        (TROT + 24, trot(30, -30, 0.0, 4)),
    ],
    # the nip: the herding crouch (the body drops 2 px, flat, head low and forward, the
    # aerial laid back), a shiver, the dart (stretched, the bar forward), the recover
    "nip": [
        (NIP, CROUCH),
        (NIP + 10, SHIVER),
        (NIP + 20, pose(lift=("loc", 0, -3.0, -0.4), pivot=(-4, 0, 0), neck=(46, 0, 0),
                        head=(-30, 0, 0), thigh_fl=(-65, 0, 0), shin_fl=(10, 0, 0),
                        thigh_fr=(-55, 0, 0), shin_fr=(20, 0, 0), thigh_bl=(55, 0, 0),
                        shin_bl=(20, 0, 0), thigh_br=(45, 0, 0), shin_br=(20, 0, 0),
                        tail1=(-75, 0, 0), tail2=(-15, 0, 0), tail3=(-5, 0, 0))),
        (NIP + 30, pose(lift=("loc", 0, -1.0, -0.8), pivot=(5, 0, 0), neck=(10, 0, 0),
                        thigh_fl=(-20, 0, 0), shin_fl=(30, 0, 0), thigh_fr=(-12, 0, 0),
                        thigh_bl=(14, 0, 0), thigh_br=(14, 0, 0),
                        tail1=(-30, 0, 10), tail2=(-10, 0, 10))),
    ],
    # the whistle: it sits back, the head up and the snout to the sky, the aerial straight
    # up and quivering; the lamp blinks twice (the next grazer's lamp blinks with it)
    "whistle": [
        (WHISTLE, pose(lift=("loc", 0, 0.6, 0.3), pivot=(-12, 0, 0), neck=(-30, 0, 0),
                       head=(-40, 0, 0), thigh_bl=(-20, 0, 0), shin_bl=(-15, 0, 0),
                       thigh_br=(-20, 0, 0), shin_br=(-15, 0, 0), tail1=(20, 0, 0),
                       tail2=(6, 0, 0))),
        (WHISTLE + 10, pose(lift=("loc", 0, 0.6, 0.4), pivot=(-14, 0, 0), neck=(-34, 0, 0),
                            head=(-44, 0, 0), thigh_bl=(-22, 0, 0), shin_bl=(-15, 0, 0),
                            thigh_br=(-22, 0, 0), shin_br=(-15, 0, 0), tail1=(20, 0, 8),
                            tail2=(6, 0, -12), tail3=(0, 0, 10))),
    ],
}

SHOTS = []
for f in ("down", "up", "right"):
    SHOTS.append((f"collie_trot_{f}", "trot", f, [TROT + 6 * i for i in range(4)], WARM))
    SHOTS.append((f"collie_nip_{f}", "nip", f, [NIP, NIP + 10, NIP + 20, NIP + 30],
                  [HOT, HOT, HOT, WARM]))
SHOTS.append(("collie_whistle_right", "whistle", "right",
              [WHISTLE, WHISTLE + 10, WHISTLE + 10, WHISTLE + 10, WHISTLE + 10, WHISTLE],
              [WARM, WARM, DARK, WARM, DARK, WARM]))
MARKS = {"lamp": "head"}
