# the vampire (plans/forms.txt pick A, the night stalker, taken as drafted 2026-12-03): the
# player changed by the pod signal, tall and slim, a high collar, an ink and navy coat with a
# wine lining (the player's red cape gone dark), snow skin, orange eyes. look concepts only
# (no sheet cells yet): VAMPIRE=a|b|c|h. the player's rig (bone names, parents, pose and
# walk keys from agent/workfiles/blender/player/rig.py) stretched to taller proportions, about 34 px in a
# 64x48 export cut to 32x48 like the wolf (h: brought down to ~24 px). the face is a small
# drawn stamp at the face mark (agent/workfiles/art/vampire/face_*.txt). export.py builds it,
# `px raster` renders it.

import importlib.util
import math
import os

_spec = importlib.util.spec_from_file_location(
    "player", os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "player", "rig.py"))
P = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(P)

# a: the count, a floor cloak closed over the body under a fan collar that frames the head;
# b: the stalker, a fitted tail coat, stand collar, free arms with talons, leaning in;
# c: folded wings, the cloak hung from two points over the shoulders, a scalloped hem;
# h: the user's pick of round 2 (2026-12-03: "A small, your hair"), A brought down beside
# the player with the player's own hair; round 3 (the user: "make the inside of the upper
# kragen in another colour"; picked red): VAMPIRE_COLLAR names the fan collar's inside
# material, the points' fronts carry it too; h with the red collar is the default (the pick)
CONCEPT = os.environ.get("VAMPIRE", "h")
COLLAR = os.environ.get("VAMPIRE_COLLAR", "vampire_collar_red")

CELL = (64, 48)
GROUND = (32.0, 46.0)
TILT = P.TILT

BONES = [
    ("root", None, (0, 0, 0), (0, 0, 1)),
    ("pivot", "root", (0, 0, 11.5), (0, 0, 12.5)),
    ("hips", "pivot", (0, 0, 10.5), (0, 0, 12.5)),
    ("spine", "hips", (0, 0, 12.5), (0, 0, 22.4)),
    ("neck", "spine", (0, 0, 22.4), (0, 0, 24.0)),
    ("head", "neck", (0, 0, 24.0), (0, 0, 32.0)),
    # a stand-in bone for the drawn face: its head is the face's middle
    ("face", "head", (0, -3.9, 27.6), (0, -4.9, 27.6)),
    ("cape", "spine", (0, 1.2, 22.4), (0, 1.8, 12.5)),
    ("cape_low", "cape", (0, 1.8, 12.5), (0, 2.4, 2.2)),
    # scales a whole cloak about the shoulders (the flare throws it wide)
    ("drape", "cape", (0, 1.2, 22.4), (0, 1.4, 20.4)),
]
for side, sx in (("L", 1), ("R", -1)):
    BONES += [
        (f"thigh.{side}", "hips", (1.4 * sx, 0, 10.5), (1.4 * sx, 0, 5.8)),
        (f"shin.{side}", f"thigh.{side}", (1.4 * sx, 0, 5.8), (1.4 * sx, 0, 1.0)),
        (f"foot.{side}", f"shin.{side}", (1.4 * sx, 0, 1.0), (1.4 * sx, -1.8, 0.6)),
        (f"upperarm.{side}", "spine", (3.9 * sx, 0, 21.4), (4.3 * sx, 0, 16.4)),
        (f"forearm.{side}", f"upperarm.{side}", (4.3 * sx, 0, 16.4), (4.5 * sx, -0.4, 11.8)),
        (f"hand.{side}", f"forearm.{side}", (4.5 * sx, -0.4, 11.8), (4.5 * sx, -0.6, 10.0)),
    ]

PARTS = []
# proxy shade centers: the coat and hair shade as one mass each; a lining shades from a
# point behind it, so its inside faces the viewer and catches the light
COAT = (0, 0.4, 15.0)
HAIR = (0, 0.6, 29.5)
BEHIND = 7.0


def part(name, bone, shape, size, at, mat, rot=(0, 0, 0), shade=None):
    PARTS.append((name, bone, shape, size, at, rot, mat, shade))


def pair(name, bone, shape, size, at, mat, rot=(0, 0, 0), shade=None):
    sided = any(b[0] == f"{bone}.L" for b in BONES)
    left, right = (f"{bone}.L", f"{bone}.R") if sided else (bone, bone)
    flipped = None if shade is None else P.mirror(shade)
    part(f"{name}.L", left, shape, size, at, mat, rot, shade)
    part(f"{name}.R", right, shape, size, P.mirror(at), mat, (rot[0], -rot[1], -rot[2]), flipped)


# an a-line shell (open in front) with its lining just inside
def shell(name, bone, size, at, rot=(0, 0, 0), lining="vampire_lining"):
    part(name, bone, "halfcone", size, at, "vampire_coat", rot, (0, at[1] - 4.0, at[2]))
    inner = (size[0] - 0.3, size[1] - 0.3, size[2] - 0.1)
    part(f"{name}_in", bone, "halfcone", inner, (at[0], at[1] + 0.15, at[2]), lining, rot,
         (0, at[1] + BEHIND, at[2]))


# the body every concept shares: dark legs, the player's boots, a slim coat, the head
pair("thigh", "thigh", "cylinder", (1.1, 1.1, 2.4), (1.4, 0, 8.2), "vampire_ink")
pair("shin", "shin", "cylinder", (0.95, 0.95, 2.4), (1.4, 0, 3.4), "vampire_ink")
pair("boot", "foot", "sphere", (1.1, 1.8, 0.85), (1.4, -0.6, 0.8), "boots")
part("waist", "hips", "sphere", (2.6, 1.9, 2.4), (0, 0.1, 12.2), "vampire_coat", shade=COAT)
part("torso", "spine", "sphere", (3.1, 2.1, 5.2), (0, 0.1, 17.6), "vampire_coat", shade=COAT)
part("neck", "neck", "cylinder", (1.1, 1.1, 1.0), (0, 0.2, 23.4), "vampire_skin")
part("head", "head", "sphere", (3.9, 3.6, 4.0), (0, -0.2, 27.8), "vampire_skin")
pair("ear", "head", "cone", (0.5, 0.4, 1.2), (4.0, 0.3, 28.4), "vampire_skin", (0, 60, 0))
# a cravat at the throat: the lining's wine, lit red
part("cravat", "spine", "sphere", (0.9, 0.5, 0.8), (0, -2.0, 22.0), "vampire_lining")

ARMS = ["upperarm.L", "upperarm.R", "forearm.L", "forearm.R", "hand.L", "hand.R"]


def arms(talons):
    pair("upperarm", "upperarm", "sphere", (1.05, 1.05, 2.7), (4.1, 0, 18.9), "vampire_coat",
         shade=COAT)
    pair("forearm", "forearm", "sphere", (0.95, 0.95, 2.4), (4.4, -0.2, 14.1), "vampire_coat",
         shade=COAT)
    pair("hand", "hand", "sphere", (0.8, 0.85, 1.0), (4.5, -0.5, 11.1), "vampire_skin")
    if talons:
        for i, dx in enumerate((-0.45, 0.45)):
            pair(f"talon{i}", "hand", "cone", (0.35, 0.35, 1.3), (4.5 + dx, -0.8, 9.3),
                 "vampire_ink", (190, 0, 0))


# slicked back black hair with a blue sheen, a widow's peak
def slicked():
    part("hair", "head", "sphere", (4.15, 3.9, 2.3), (0, 0.5, 31.0), "vampire_hair",
         shade=HAIR)
    part("hair_back", "head", "sphere", (4.0, 2.6, 3.9), (0, 1.9, 28.0), "vampire_hair",
         shade=HAIR)
    part("peak", "head", "cone", (1.0, 0.6, 1.2), (0, -3.6, 29.8), "vampire_hair",
         (180, 0, 0), HAIR)


# the player's own hair (player/rig.py: cap, back, sideburns, spikes) on the smaller head
def players_hair(k=0.87, shift=(0, -0.2, 0), color="vampire_hair"):
    for name, bone, shape, size, at, rot, mat, shade in P.PARTS:
        if mat == "hair":
            part(name, "head", shape, tuple(v * k for v in size),
                 (at[0] * k + shift[0], at[1] * k + shift[1], 27.8 + (at[2] - 14.4) * k +
                  shift[2]), color, rot, HAIR)


# the flare's wings: parts given as they sit with the arms raised RAISE deg out to the sides
# (the left side; the right mirrors), turned back about the shoulder into the rest pose,
# shown only while the arms are up
RAISE = 95
WINGS = []


def turn_y(p, deg, about):
    a = math.radians(deg)
    x, z = p[0] - about[0], p[2] - about[2]
    return (about[0] + x * math.cos(a) + z * math.sin(a), p[1],
            about[2] - x * math.sin(a) + z * math.cos(a))


def spread(name, shape, size, at, rot, mat, shade):
    for side, sx in (("L", 1), ("R", -1)):
        shoulder = (3.9 * sx, 0, 21.4)
        part(f"{name}.{side}", f"upperarm.{side}", shape, size,
             turn_y((at[0] * sx, at[1], at[2]), RAISE * sx, shoulder), mat,
             (rot[0], (rot[1] + RAISE) * sx, 0),
             turn_y((shade[0] * sx, shade[1], shade[2]), RAISE * sx, shoulder))
        WINGS.append(f"{name}.{side}")


# a wing from the hand down to the hem behind the body: lining in front, coat behind
def wing():
    spread("wing_in", "cone", (4.5, 0.3, 8.0), (9.5, 1.2, 14.5), (0, 25, 0), "vampire_lining",
           (9.5, 8.0, 14.5))
    spread("wing_out", "cone", (4.6, 0.3, 8.1), (9.5, 1.7, 14.5), (0, 25, 0), "vampire_coat",
           (9.5, -5.0, 14.5))


# a bat's wing: ink ribs from the hand to points along the hem, the hem scalloped between
def bat_wing():
    hand = (13.6, 1.0, 21.6)
    for i, tip in enumerate(((2.6, 1.0, 8.4), (6.4, 1.0, 6.4), (10.2, 1.0, 5.0))):
        d = [t - h for t, h in zip(tip, hand)]
        ln = math.hypot(d[0], d[2]) / 2
        mid = tuple((t + h) / 2 for t, h in zip(tip, hand))
        spread(f"rib{i}", "cylinder", (0.5, 0.5, ln), mid,
               (0, math.degrees(math.atan2(d[0], d[2])), 0), "vampire_ink", mid)
    for i, (x, z) in enumerate(((4.5, 7.0), (8.3, 5.4))):
        spread(f"scallop_w{i}", "cone", (1.4, 0.3, 1.3), (x, 1.3, z), (180, 0, 0),
               "vampire_lining", (x, 8.0, z))


FAN = (0, 180, 0)
if CONCEPT in ("a", "h"):
    # the cloak to the ground, closed over the arms; a fan collar standing behind the head,
    # wine inside (h: COLLAR), two points past the ears
    shell("cloak", "drape", (8.6, 6.2, 10.0), (0, 1.4, 12.2))
    part("hem", "drape", "halfcone", (9.0, 6.4, 1.2), (0, 1.6, 2.4), "vampire_coat",
         shade=COAT)
    part("mantle", "spine", "sphere", (4.8, 2.6, 1.6), (0, 0.4, 21.8), "vampire_coat",
         shade=COAT)
    shell("collar", "spine", (6.4, 3.2, 2.8), (0, 2.4, 26.4), FAN,
          COLLAR if CONCEPT == "h" else "vampire_lining")
    pair("collar_point", "spine", "cone", (0.9, 0.7, 2.0), (6.0, 2.2, 29.8), "vampire_coat",
         (0, 25, 0))
    if CONCEPT == "h":
        # the hair hides all of the fan's inside but the cheeks: the points' fronts carry it
        pair("collar_point_in", "spine", "cone", (0.7, 0.5, 1.7), (6.0, 1.9, 29.8), COLLAR,
             (0, 25, 0), (6.0, 2.2 + BEHIND, 29.8))
        players_hair(0.95, (0, 0, -0.5), "vampire_hair_dim")
    else:
        slicked()
    arms(False)
    wing()
    HIDDEN = ARMS
elif CONCEPT == "b":
    # the short cape: a broad mantle over the shoulders, the cape behind to the hips ending
    # in two tails to the knees, slim legs under it (wide over narrow, the count upside
    # down); a stand collar with points beside the jaw, free arms with talons, leaning in;
    # the player's own spiky hair, the hood risen into the collar
    part("mantle", "spine", "sphere", (5.4, 3.0, 2.6), (0, 0.6, 20.6), "vampire_coat",
         shade=COAT)
    shell("cape_back", "cape", (6.2, 4.0, 4.4), (0, 1.4, 16.6))
    for i, sx in enumerate((-1, 1)):
        part(f"tail{i}", "cape_low", "cone", (1.6, 0.8, 3.0), (2.4 * sx, 3.8, 9.6),
             "vampire_coat", (200, -15 * sx, 0), shade=COAT)
    shell("collar", "spine", (6.0, 3.2, 3.0), (0, 2.0, 26.0), FAN)
    pair("collar_point", "spine", "cone", (0.8, 0.6, 1.8), (5.7, 1.8, 29.2), "vampire_coat",
         (0, 20, 0))
    players_hair()
    arms(True)
    HIDDEN = []
else:
    # folded wings: the cloak hangs from two tall points over the shoulders (the wings'
    # wrists), wraps the body, ends in four scallops
    shell("cloak", "drape", (7.4, 5.6, 9.2), (0, 1.3, 13.2))
    for i, (x, y) in enumerate(((-5.0, 1.6), (-1.7, 2.6), (1.7, 2.6), (5.0, 1.6))):
        part(f"scallop{i}", "drape", "cone", (1.9, 0.9, 1.7), (x, y, 3.4), "vampire_coat",
             (180, 0, 0), shade=COAT)
    pair("wing_tip", "upperarm", "cone", (1.7, 1.2, 4.6), (7.4, 1.6, 25.6), "vampire_coat",
         (0, 22, 0), shade=COAT)
    pair("wing_web", "upperarm", "cone", (2.0, 1.4, 4.0), (6.0, 1.4, 20.0), "vampire_coat",
         (180, 0, 0), shade=COAT)
    part("collar", "spine", "cylinder", (2.4, 2.1, 1.2), (0, 0.6, 23.4), "vampire_coat",
         shade=COAT)
    slicked()
    arms(False)
    wing()
    bat_wing()
    HIDDEN = ARMS

# the count (VLEVEL 1 2 3, the user's pick of 2026-12-23, picks/vampire-body-count-*): head, collar
# and coat are drawn, art/vampire/puppet.py hangs them on this rig's marks and takes its arms and
# legs; here the cloak only tells the frames that wear one
LEVEL = int(os.environ.get("VLEVEL", "0"))
if LEVEL:
    PARTS[:] = [p for p in PARTS if p[1] != "head" and not p[0].startswith(("collar", "cravat"))]
    PARTS[:] = [p[:6] + ("vampire_ink",) + p[7:] if p[0].startswith("boot") else p for p in PARTS]

# h: A brought down beside the player (23 px; A stood 36): the body under the neck at KZ
# of its height and KW of its width, the head and all over the neck (hair, collar) kept and
# lowered onto it, the boots kept, the arms (shown only in the flare) at KW about the
# shoulder so the flare still spreads wide, the wings on them placed the same way but WZ high
# (in the raised pose) so they end above the ground, their panels A's width so no ground
# shows between them and the cloak
KZ, KW, WZ, NECK = 0.5, 0.8, 0.6, 24.0
if CONCEPT == "h":
    def squash(p):
        return (p[0] * KW, p[1] * KW, p[2] * KZ)

    def lower(p):
        return (p[0], p[1], p[2] - NECK * (1 - KZ))

    def flat(p):
        return (p[0] * KW, p[1] * KW, p[2])

    def about(bone, high):
        sx = 1 if bone.endswith(".L") else -1
        s0 = (3.9 * sx, 0, 21.4)

        def f(p):
            r = turn_y(p, -RAISE * sx, s0)
            r = (s0[0] + (r[0] - s0[0]) * KW, r[1] * KW, s0[2] + (r[2] - s0[2]) * high)
            return tuple(a + v - c for a, v, c in zip(squash(s0), turn_y(r, RAISE * sx, s0),
                                                      s0))
        return f

    def fit(name, bone, z):
        if bone in ("head", "face"):
            return lower, (1, 1, 1)
        if name in WINGS:
            return about(bone, WZ), (1, KW, WZ)
        if bone.startswith(("upperarm", "forearm", "hand")):
            return about(bone, KW), (KW, KW, KW)
        if bone.startswith("foot"):
            return flat, (KW, KW, 1)
        if z > NECK:
            return lower, (1, 1, 1)
        return squash, (KW, KW, KZ)

    BONES = [(n, par, *(fit(n, n, h[2])[0](q) for q in (h, t))) for n, par, h, t in BONES]
    for i, (n, b, shape, size, at, rot, mat, shade) in enumerate(PARTS):
        f, k = fit(n, b, at[2])
        PARTS[i] = (n, b, shape, tuple(v * c for v, c in zip(size, k)), f(at), rot, mat,
                    None if shade is None else f(shade))

# where the drawn coat ends: a stand-in at the cape's tip, its mark (art/vampire/puppet.py)
if LEVEL:
    tip = next(t for n, _, _, t in BONES if n == "cape_low")
    BONES.append(("hem", "cape_low", tip, (tip[0], tip[1], tip[2] - 1)))

NAMES = {b for b, *_ in BONES}
REST = {b: (0, 0, 0) for b in NAMES}
REST["root"] = ("loc", 0, 0, 0)
REST["drape"] = ("scale", 1.0)
# b leans in like a stalker: the body forward from the hips, the head held level
LEAN = dict(pivot=(10, 0, 0), neck=(-6, 0, 0), head=(-4, 0, 0),
            upperarm_L=(-10, 0, -4), upperarm_R=(-10, 0, 4), forearm_L=(-24, 0, 0),
            forearm_R=(-24, 0, 0)) if CONCEPT == "b" else {}


def pose(**bones):
    p = dict(REST)
    for k, v in dict(LEAN, **bones).items():
        p[k.replace("_L", ".L").replace("_R", ".R")] = v
    return p


def from_player(p):
    return pose(**{k.replace(".L", "_L").replace(".R", "_R"): v for k, v in p.items()
                   if v != P.REST.get(k)})


IDLE, WALK, SIG = 0, 1000, 2000

ACTIONS = {
    "idle": [
        (IDLE, pose()),
        (IDLE + 40, pose(root=("loc", 0, 0, -0.5), spine=(2, 0, 0), cape=(3, 0, 0),
                         cape_low=(2, 0, 0))),
        (IDLE + 80, pose()),
    ],
    # the player's walk keys on the long legs: a longer stride, the coat swinging
    "walk": [(WALK + 8 * i, from_player(P.walk_pose(i % 3, "L" if i < 3 else "R")))
             for i in range(6)] + [(WALK + 48, from_player(P.walk_pose(0, "L")))],
}
if CONCEPT == "b":
    # the lunge: coiled low, then one talon driven out, the tails flying back
    ACTIONS["sig"] = [
        (SIG, pose(root=("loc", 0, 0, -1.2), pivot=(20, -16, 0), upperarm_R=(30, 0, 30),
                   forearm_R=(-90, 0, 0), upperarm_L=(-30, 0, -20), thigh_L=(-40, 0, 0),
                   shin_L=(40, 0, 0), thigh_R=(-10, 0, 0), shin_R=(30, 0, 0),
                   cape=(-20, 0, 0), cape_low=(-10, 0, 0))),
        (SIG + 10, pose(root=("loc", 0, 0, -1.6), pivot=(34, 18, 0), neck=(-20, 0, 0),
                        upperarm_R=(-95, 0, -6), forearm_R=(-4, 0, 0),
                        upperarm_L=(40, 0, -30), forearm_L=(-30, 0, 0), thigh_L=(-60, 0, 0),
                        shin_L=(30, 0, 0), thigh_R=(30, 0, 0), shin_R=(20, 0, 0),
                        cape=(-60, 0, 0), cape_low=(-30, 0, 0))),
        (SIG + 20, pose(root=("loc", 0, 0, -1.0), pivot=(24, 10, 0), neck=(-12, 0, 0),
                        upperarm_R=(-60, 0, 0), forearm_R=(-30, 0, 0),
                        upperarm_L=(20, 0, -20), thigh_L=(-40, 0, 0), shin_L=(30, 0, 0),
                        thigh_R=(16, 0, 0), shin_R=(16, 0, 0), cape=(-30, 0, 0),
                        cape_low=(-16, 0, 0))),
    ]
else:
    # the flare: hunched under the cloak, then risen off the ground with the arms thrown
    # out and the cloak flung wide behind them, the lining shown; settling
    ACTIONS["sig"] = [
        (SIG, pose(root=("loc", 0, 0, -0.8), spine=(14, 0, 0), neck=(-8, 0, 0),
                   upperarm_L=(-30, 0, -10), upperarm_R=(-30, 0, 10), forearm_L=(-60, 0, 0),
                   forearm_R=(-60, 0, 0), cape=(12, 0, 0))),
        (SIG + 10, pose(root=("loc", 0, 0, 2.2), spine=(-8, 0, 0), neck=(-6, 0, 0),
                        upperarm_L=(0, 0, -95), upperarm_R=(0, 0, 95),
                        forearm_L=(0, 0, -15), forearm_R=(0, 0, 15), cape=(-28, 0, 0),
                        drape=("scale", 1.1), thigh_L=(-10, 0, -6), thigh_R=(-10, 0, 6),
                        shin_L=(20, 0, 0), shin_R=(20, 0, 0))),
        (SIG + 20, pose(root=("loc", 0, 0, 1.2), spine=(-4, 0, 0), upperarm_L=(0, 0, -70),
                        upperarm_R=(0, 0, 70), forearm_L=(0, 0, -30), forearm_R=(0, 0, 30),
                        cape=(-18, 0, 0), drape=("scale", 1.05))),
    ]

# h from behind: the player's back hair, back spikes and sideburns cut through the collar,
# their depth lines draw a face on the back of the head; the collar covers them anyway
BACK = ["hair_back", "spike9", "spike10", "spike11", "sideburn.L", "sideburn.R"]
BACK = BACK if CONCEPT == "h" else []
SHOTS = []
for f in ("down", "up", "right"):
    back = BACK if f == "up" else []
    SHOTS.append((f"vamp_idle_{f}", "idle", f, [IDLE, IDLE + 40], HIDDEN + WINGS + back))
    SHOTS.append((f"vamp_walk_{f}", "walk", f, [WALK + 8 * i for i in range(6)],
                  HIDDEN + WINGS + back))
    SHOTS.append((f"vamp_sig_{f}", "sig", f, [SIG, SIG + 10, SIG + 20],
                  [HIDDEN + WINGS + back, back, back]))
MARKS = {"face": "face"}
