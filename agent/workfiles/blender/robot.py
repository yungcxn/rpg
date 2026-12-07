# the rogue robot as direction c sees it (kb/directions.md): a grazer, an old lawn bot gone
# wild. a beetle shell (blue, the scrap it sheds is blue) with moss and rust on it, four
# jointed legs, a lamp eye on a short neck that tells its mood (warm, hot before it
# strikes, off when stunned), a feeler. 16x16 (the walk 48x16, its snout reaches past),
# drawn facing right (the game mirrors it).
# units are art px, z up, facing -y. export.py builds it, `px rasterize` puts it.

CELL = (48, 16)
GROUND = (23.5, 15.0)
TILT = 0.3

BONES = [
    ("root", None, (0, 0, 0), (0, 0, 1)),
    ("pivot", "root", (0, 0, 4.8), (0, 0, 5.8)),
    ("body", "pivot", (0, 1.0, 5.0), (0, -3.6, 5.6)),
    ("neck", "body", (0, -3.6, 5.6), (0, -5.0, 6.4)),
    ("eye", "neck", (0, -5.0, 6.4), (0, -6.4, 6.6)),
    ("feeler", "neck", (0.5, -4.8, 7.6), (0.9, -4.4, 9.6)),
]
LEGS = {"fl": (2.9, -2.3), "fr": (-2.9, -2.3), "bl": (2.9, 2.6), "br": (-2.9, 2.6)}
for leg, (x, y) in LEGS.items():
    sx = 1 if x > 0 else -1
    BONES += [
        (f"thigh.{leg}", "body", (x, y, 4.6), (x + 1.4 * sx, y, 3.4)),
        (f"shin.{leg}", f"thigh.{leg}", (x + 1.4 * sx, y, 3.4), (x + 1.0 * sx, y, 0.4)),
    ]

SHELL = (0, 0.6, 4.4)
PARTS = []


def part(name, bone, shape, size, at, mat, rot=(0, 0, 0), shade=None):
    PARTS.append((name, bone, shape, size, at, rot, mat, shade))


# the shell, its dark underside and the mower skirt, moss on the back, rust on the flanks
part("shell", "body", "sphere", (4.6, 5.4, 3.2), (0, 0.6, 6.3), "shell", shade=SHELL)
part("rim", "body", "cylinder", (4.4, 5.2, 0.45), (0, 0.6, 4.6), "joint")
part("belly", "body", "sphere", (3.6, 4.4, 1.0), (0, 0.6, 4.2), "joint")
part("moss", "body", "sphere", (2.6, 3.0, 1.1), (0.6, 1.6, 9.0), "moss", shade=SHELL)
part("moss_tuft", "body", "cone", (0.8, 0.8, 1.0), (1.4, 2.8, 9.9), "moss", (-25, 15, 0))
part("moss_tuft2", "body", "cone", (0.7, 0.7, 0.9), (-0.6, 0.4, 9.9), "moss", (20, -10, 0))
part("rust.L", "body", "sphere", (1.0, 1.6, 1.1), (4.0, 1.6, 6.4), "rust", shade=SHELL)
part("rust.R", "body", "sphere", (0.7, 1.0, 0.6), (-4.2, 3.6, 6.6), "rust", shade=SHELL)
# neck and head: a stubby neck, a round head with the lamp eye looking ahead
part("neck", "neck", "cylinder", (0.8, 0.8, 0.9), (0, -4.4, 6.0), "joint", (70, 0, 0))
part("head", "eye", "sphere", (2.2, 2.0, 2.0), (0, -5.4, 6.8), "shell", shade=(0, -5.0, 6.6))
part("lamp", "eye", "sphere", (1.5, 0.9, 1.5), (0, -7.0, 7.0), "lamp")
part("lamp_hot", "eye", "sphere", (1.5, 0.9, 1.5), (0, -7.0, 7.0), "lamp_hot")
part("lamp_off", "eye", "sphere", (1.5, 0.9, 1.5), (0, -7.0, 7.0), "lamp_off")
part("feeler", "feeler", "cylinder", (0.22, 0.22, 1.1), (0.7, -4.6, 8.6), "joint", (-12, 8, 0))
part("feeler_tip", "feeler", "sphere", (0.5, 0.5, 0.5), (0.9, -4.4, 9.8), "rust")
# legs: thigh, shin, a foot
for leg, (x, y) in LEGS.items():
    sx = 1 if x > 0 else -1
    part(f"thigh.{leg}", f"thigh.{leg}", "cylinder", (0.55, 0.55, 0.95),
         (x + 0.7 * sx, y, 4.0), "joint", (0, 50 * sx, 0))
    part(f"shin.{leg}", f"shin.{leg}", "cylinder", (0.5, 0.5, 1.5),
         (x + 1.2 * sx, y, 1.9), "joint", (0, -8 * sx, 0))
    part(f"foot.{leg}", f"shin.{leg}", "sphere", (0.65, 0.8, 0.45), (x + 1.0 * sx, y - 0.2, 0.45),
         "joint")

LAMP_WARM = ["lamp_hot", "lamp_off"]
LAMP_HOT = ["lamp", "lamp_off"]
LAMP_DARK = ["lamp", "lamp_hot"]

REST = {b: (0, 0, 0) for b, *_ in BONES}
REST["root"] = ("loc", 0, 0, 0)


def pose(**bones):
    p = dict(REST)
    for k, v in bones.items():
        p[k.replace("_f", ".f").replace("_b", ".b")] = v
    return p


def step(lift_a, lift_b, bob):
    # diagonal pairs: front left with back right (a), front right with back left (b);
    # thigh rx: + swings a leg back, - forward
    return pose(
        root=("loc", 0, 0, bob),
        thigh_fl=(-lift_a, 0, 0), thigh_br=(-lift_a, 0, 0),
        thigh_fr=(-lift_b, 0, 0), thigh_bl=(-lift_b, 0, 0),
        shin_fl=(abs(lift_a) * 0.6, 0, 0), shin_br=(abs(lift_a) * 0.6, 0, 0),
        shin_fr=(abs(lift_b) * 0.6, 0, 0), shin_bl=(abs(lift_b) * 0.6, 0, 0),
        neck=(-4 if bob > 0 else 4, 0, 0),
    )


WALK, ALERT, WINDUP, LUNGE, RECOVER, STAGGER, WRECK = 0, 100, 200, 300, 400, 500, 600

ACTIONS = {
    "walk": [
        (WALK, step(28, -28, 0.0)),
        (WALK + 8, step(0, 0, 0.6)),
        (WALK + 16, step(-28, 28, 0.0)),
        (WALK + 24, step(0, 0, 0.6)),
        (WALK + 32, step(28, -28, 0.0)),
    ],
    # rears up: the head lifts, the feeler stands, the eye wide
    "alert": [(ALERT, pose(root=("loc", 0, 0, 0.8), pivot=(-16, 0, 0), neck=(-20, 0, 0),
                           eye=(-10, 0, 0), feeler=(-20, 0, 0), thigh_bl=(14, 0, 0),
                           thigh_br=(14, 0, 0), thigh_fl=(-10, 0, 0), thigh_fr=(-10, 0, 0)))],
    # crouched, head low, the back legs loaded; the second frame shivers
    "windup": [
        (WINDUP, pose(root=("loc", 0, 0.0, -1.1), pivot=(10, 0, 0), neck=(16, 0, 0),
                      thigh_bl=(-30, 0, 0), thigh_br=(-30, 0, 0), shin_bl=(40, 0, 0),
                      shin_br=(40, 0, 0), thigh_fl=(14, 0, 0), thigh_fr=(14, 0, 0),
                      feeler=(30, 0, 0))),
        (WINDUP + 10, pose(root=("loc", 0.0, 0.5, -1.2), pivot=(12, 0, 3), neck=(18, 0, 0),
                           thigh_bl=(-34, 0, 0), thigh_br=(-34, 0, 0), shin_bl=(44, 0, 0),
                           shin_br=(44, 0, 0), thigh_fl=(16, 0, 0), thigh_fr=(16, 0, 0),
                           feeler=(36, 0, 0))),
    ],
    # flying forward: stretched long, front legs reaching, back legs kicked out
    "lunge": [(LUNGE, pose(root=("loc", 0, 0, 1.2), pivot=(8, 0, 0), neck=(-6, 0, 0),
                           thigh_fl=(-50, 0, 0), thigh_fr=(-50, 0, 0), shin_fl=(-20, 0, 0),
                           shin_fr=(-20, 0, 0), thigh_bl=(55, 0, 0), thigh_br=(55, 0, 0),
                           shin_bl=(10, 0, 0), shin_br=(10, 0, 0), feeler=(50, 0, 0)))],
    # landed, settling: low, legs splayed out a little
    "recover": [(RECOVER, pose(root=("loc", 0, 0, -0.7), pivot=(4, 0, 0), neck=(8, 0, 0),
                               thigh_fl=(-14, 0, 0), thigh_fr=(-14, 0, 0), thigh_bl=(12, 0, 0),
                               thigh_br=(12, 0, 0), feeler=(18, 0, 0)))],
    # knocked sideways: tipped onto its far legs, the head drooping, the eye out
    "stagger": [(STAGGER, pose(root=("loc", 0, 0, 0.2), pivot=(-8, 18, 0), neck=(24, 0, 10),
                               eye=(10, 0, 0), thigh_fl=(-30, 0, 0), thigh_fr=(20, 0, 0),
                               thigh_bl=(30, 0, 0), thigh_br=(-10, 0, 0), feeler=(40, 0, 20)))],
    # on its back, legs folded up, dark
    "wreck": [(WRECK, pose(root=("loc", 0, 0, 2.6), pivot=(0, 160, 0), neck=(30, 0, 0),
                           thigh_fl=(-40, 0, 0), thigh_fr=(-40, 0, 0), thigh_bl=(40, 0, 0),
                           thigh_br=(40, 0, 0), shin_fl=(60, 0, 0), shin_fr=(60, 0, 0),
                           shin_bl=(60, 0, 0), shin_br=(60, 0, 0), feeler=(60, 0, 0)))],
}

SHOTS = [
    ("robot_walk", "walk", "right", [WALK + 8 * i for i in range(4)], LAMP_WARM),
    ("robot_alert", "alert", "right", [ALERT], LAMP_WARM),
    ("robot_windup", "windup", "right", [WINDUP, WINDUP + 10], LAMP_HOT),
    ("robot_lunge", "lunge", "right", [LUNGE], LAMP_HOT),
    ("robot_recover", "recover", "right", [RECOVER], LAMP_WARM),
    ("robot_stagger", "stagger", "right", [STAGGER], LAMP_DARK),
    ("robot_wreck", "wreck", "right", [WRECK], LAMP_DARK),
]
