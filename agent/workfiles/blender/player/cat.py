# Kittygun (kb/design/weapons.txt Kittygun): a real barn cat carried like a rifle, its rump at
# the chest, the right hand under its belly, the left under its chest, the head forward, the
# bursts out of its mouth. The levels (line c of the concept page): a black tom, a ginger young cat
# and a snow kitten (a bigger head on a shorter body, stubby legs). Drawn as an overlay (kb/design/
# weapons.txt Art path): the bodies with the cat hidden, shared by the levels, and each cat alone;
# mark cat places it per body frame. The drawn heads are pasted at the neck by the sheet spec.
import importlib.util
import math
import os

_spec = importlib.util.spec_from_file_location(
    "player", os.path.join(os.path.dirname(os.path.abspath(__file__)), "rig.py"))
P = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(P)

CELL, GROUND, TILT = P.CELL, P.GROUND, P.TILT
BONES = list(P.BONES)
PARTS = list(P.PARTS)
WELD = dict(P.WELD)
MARKS = dict(P.MARKS)

# size: scale of the whole cat; head: the head's own extra scale; legs: leg length scale
SIZES = {
    "adult": dict(s=1.0, head=1.0, body=1.0, legs=1.0, ear=1.0),
    "young": dict(s=0.85, head=1.05, body=0.9, legs=0.9, ear=1.05),
    "kitten": dict(s=0.7, head=1.25, body=0.78, legs=0.7, ear=1.15),
}
COATS = {"ginger": "cat_ginger", "black": "cat_black", "snow": "cat_snow"}
LOOKS = [("adult", "black"), ("young", "ginger"), ("kitten", "snow")]

# where the cat sits at rest (player space, facing -y): its rump against the chest, a bit to
# the right shoulder's side
X0, Y0, Z0 = -2.2, -2.2, 7.8


def part(name, bone, shape, size, at, mat, rot=(0, 0, 0), shade=None):
    PARTS.append((name, bone, shape, size, at, rot, mat, shade))


def build(size, coat):
    tag = f"{size}_{coat}"
    k = SIZES[size]
    s = k["s"]
    mat = COATS[coat]
    hs = s * k["head"]
    bl = 2.9 * s * k["body"]
    # body center, chest, head along -y
    body = (X0, Y0 - bl, Z0)
    chest = (X0, Y0 - 2 * bl + 0.6 * s, Z0 + 0.2 * s)
    head = (X0, chest[1] - 2.0 * hs, Z0 + 1.6 * hs)
    root = f"cat.{tag}"
    hb = f"cat_head.{tag}"
    BONES.append((root, "spine", (X0, Y0, Z0), (X0, Y0 - 1, Z0)))
    BONES.append((hb, root, (X0, chest[1], Z0 + 0.6 * s), head))
    tails = []
    t0 = (X0, Y0 - 0.4 * s, Z0 + 0.6 * s)
    t1 = (X0 - 0.3 * s, Y0 - 0.2 * s, Z0 - 2.2 * s)
    t2 = (X0 - 0.4 * s, Y0 - 0.6 * s, Z0 - 4.2 * s)
    t3 = (X0 - 0.3 * s, Y0 - 3.2 * s, Z0 - 4.6 * s)
    for i, (a, b) in enumerate(((t0, t1), (t1, t2), (t2, t3)), 1):
        name = f"cat_tail{i}.{tag}"
        BONES.append((name, root if i == 1 else f"cat_tail{i - 1}.{tag}", a, b))
        tails.append((name, a, b))
    shade = (X0, body[1], Z0 + 0.4)
    part(f"cat_body.{tag}", root, "sphere", (1.6 * s, bl + 0.4 * s, 1.5 * s), body, mat,
         shade=shade)
    part(f"cat_chest.{tag}", root, "sphere", (1.6 * s, 1.5 * s, 1.6 * s), chest, mat,
         shade=shade)
    hx, hy, hz = head
    part(f"cat_skull.{tag}", hb, "sphere", (2.3 * hs, 1.9 * hs, 1.9 * hs), head, mat,
         shade=head)
    part(f"cat_muzzle.{tag}", hb, "sphere", (1.0 * hs, 0.8 * hs, 0.7 * hs),
         (hx, hy - 1.5 * hs, hz - 0.6 * hs), mat, shade=head)
    part(f"cat_nose.{tag}", hb, "sphere", (0.3 * hs, 0.25, 0.25),
         (hx, hy - 2.3 * hs, hz - 0.3 * hs), "cat_nose")
    mouth = (hx, hy - 2.2 * hs, hz - 1.0 * hs)
    BONES.append((f"cat_muzzle.{tag}", hb, mouth, (hx, mouth[1] - 1, mouth[2])))
    MARKS[f"muzzle_{tag}"] = f"cat_muzzle.{tag}"
    part(f"cat_mouth.{tag}", hb, "sphere", (0.55 * hs, 0.4, 0.45 * hs),
         (hx, hy - 2.2 * hs, hz - 1.0 * hs), "cat_mouth")
    for side, sx in (("L", 1), ("R", -1)):
        e = k["ear"] * hs
        part(f"cat_ear.{side}.{tag}", hb, "cone", (1.0 * e, 0.55 * e, 1.7 * e),
             (hx + 1.3 * sx * hs, hy + 0.1 * hs, hz + 2.2 * hs), mat, (-8, -14 * sx, 0))
        part(f"cat_eye.{side}.{tag}", hb, "sphere", (0.35 * hs, 0.2, 0.3 * hs),
             (hx + 0.95 * sx * hs, hy - 1.7 * hs, hz + 0.35 * hs), "cat_eye")
        # the legs hang under the body, front under the chest, hind under the rump
        lg = 2.6 * s * k["legs"]
        for end, y in (("f", chest[1]), ("h", Y0 - 0.6 * s)):
            top = (X0 + 0.9 * sx * s, y, Z0 - 0.6 * s)
            paw = (top[0], y - 0.3 * s, top[2] - lg)
            leg = f"cat_leg_{end}.{side}.{tag}"
            BONES.append((leg, root, top, paw))
            part(leg, leg, "cylinder", (0.5 * s, 0.5 * s, lg / 2),
                 ((top[0] + paw[0]) / 2, y - 0.15 * s, (top[2] + paw[2]) / 2), mat)
            part(f"cat_paw_{end}.{side}.{tag}", leg, "sphere", (0.55 * s, 0.6 * s, 0.45 * s),
                 paw, mat)
    for name, a, b in tails:
        mid = tuple((a[i] + b[i]) / 2 for i in range(3))
        n = sum((b[i] - a[i]) ** 2 for i in range(3)) ** 0.5
        rx = math.degrees(math.asin(-(b[1] - a[1]) / n))
        ry = math.degrees(math.atan2(b[0] - a[0], b[2] - a[2]))
        part(f"cat_tail.{name}", name, "cylinder", (0.75 * s, 0.75 * s, n / 2 + 0.2), mid, mat,
             (rx, ry, 0))
    for n, *_ in PARTS:
        if n.startswith("cat_") and n.endswith(tag) and not n.startswith(
                ("cat_eye", "cat_nose", "cat_mouth")):
            WELD[n] = f"cat_{tag}"
    return tag


TAGS = [build(size, coat) for size, coat in LOOKS]
CAT_PARTS = {t: [n for n, *_ in PARTS if n.startswith("cat_") and n.endswith(t)] for t in TAGS}

pose = P.pose
HEAD = P.HEAD
D = dict

# the carry: the arms forward, the right hand low under the belly, the left under the chest; the
# legs stand braced while it fires, and walk, idle and run keep the arms on the cat
ARMS = D(upperarm_R=(-34, 0, 14), forearm_R=(-60, 0, -24), upperarm_L=(-58, 0, -26),
         forearm_L=(-56, 0, 30))
LEGS = D(thigh_L=(-14, 0, 0), shin_L=(10, 0, 0), thigh_R=(10, 0, 0), shin_R=(6, 0, 0))
AIM = D(ARMS, **LEGS, spine=(4, 0, 0), cape=(4, 0, 0))
FIRE = dict(AIM, spine=(0, 0, 0), root=("loc", 0, 0.3, 0), cape=(8, 0, 0))
KICK = dict(AIM, spine=(-4, 0, 0), root=("loc", 0, 0.5, 0), cape=(12, 0, 0))
# the pounce lets go: both arms flung out ahead, the cat gone from them
RELEASE = D(LEGS, spine=(10, 0, 0), upperarm_R=(-84, 0, 10), forearm_R=(-14, 0, 0),
            upperarm_L=(-84, 0, -10), forearm_L=(-14, 0, 0), cape=(10, 0, 0))
for t in TAGS:
    AIM[f"cat_{t}"] = (0, 0, 0)
    FIRE[f"cat_{t}"] = (-4, 0, 0)
    FIRE[f"cat_head_{t}"] = (-10, 0, 0)
    KICK[f"cat_{t}"] = (6, 0, 0)
    KICK[f"cat_head_{t}"] = (-14, 0, 0)
    for i in (1, 2, 3):
        KICK[f"cat_tail{i}_{t}"] = (0, 0, 16)
        FIRE[f"cat_tail{i}_{t}"] = (0, 0, -8)
# the pounce, the cat alone: the leap flat and long, head low and the tail streaming back; the
# rake reared up on the prey, head thrown forward
LEAP, RAKE = {}, {}
for t in TAGS:
    LEAP[f"cat_{t}"] = (-14, 0, 0)
    LEAP[f"cat_head_{t}"] = (6, 0, 0)
    RAKE[f"cat_{t}"] = (40, 0, 0)
    RAKE[f"cat_head_{t}"] = (-30, 0, 0)
    for i in (1, 2, 3):
        LEAP[f"cat_tail{i}_{t}"] = (-24, 0, 0)
        RAKE[f"cat_tail{i}_{t}"] = (-10, 0, 10)
    for side in ("L", "R"):
        LEAP[f"cat_leg_f_{side}_{t}"] = (-75, 0, 0)
        LEAP[f"cat_leg_h_{side}_{t}"] = (70, 0, 0)
        RAKE[f"cat_leg_f_{side}_{t}"] = (-120 if side == "L" else -95, 0, 0)
        RAKE[f"cat_leg_h_{side}_{t}"] = (-35, 0, 0)


def bone_names(d):
    out = {}
    for k, v in d.items():
        key = k.replace("_L", ".L").replace("_R", ".R")
        for t in TAGS:
            key = key.replace(f"_{t}", f".{t}")
        out[key] = v
    return out


def cat_pose(d, base=None):
    p = dict(base) if base else pose()
    for b, *_ in BONES:
        p.setdefault(b, (0, 0, 0))
    p.update(bone_names(d))
    return p


BASE = 62000
CAT_IDLE, CAT_WALK, CAT_RUN = 62100, 62200, 62300
ACTIONS = {
    "cat_aim": [(BASE, cat_pose(AIM)), (BASE + 4, cat_pose(FIRE)), (BASE + 8, cat_pose(KICK)),
                (BASE + 12, cat_pose(RELEASE)), (BASE + 16, cat_pose(dict(AIM, **LEAP))),
                (BASE + 20, cat_pose(dict(AIM, **RAKE)))],
    "cat_idle": [(CAT_IDLE + t - P.IDLE, cat_pose(ARMS, p)) for t, p in P.ACTIONS["idle"]],
    "cat_walk": [(CAT_WALK + t - P.WALK, cat_pose(ARMS, p)) for t, p in P.ACTIONS["walk"]],
    "cat_run": [(CAT_RUN + t - P.RUN, cat_pose(ARMS, p)) for t, p in P.ACTIONS["run"]],
}
BODY = [n for n, *_ in P.PARTS]
CATS = [n for t in TAGS for n in CAT_PARTS[t]]
MARKS["cat"] = f"cat.{TAGS[0]}"
SHOTS = []
for f in ("down", "up", "right", "left"):
    hide = CATS + HEAD
    SHOTS.append((f"cat_idle_{f}", "cat_idle", f, [CAT_IDLE, CAT_IDLE + 40], hide))
    SHOTS.append((f"cat_walk_{f}", "cat_walk", f, [CAT_WALK + 8 * i for i in range(6)], hide))
    SHOTS.append((f"cat_run_{f}", "cat_run", f, [CAT_RUN + P.run_frame * i for i in range(6)],
                  hide))
    # aim, fire, kick, release, aim again (the shots settle back; the body as at BASE)
    SHOTS.append((f"cat_aim_{f}", "cat_aim", f, [BASE + 4 * i for i in range(5)], hide))
    # each cat alone: aim (mouth shut), fire, kick, the leap and the rake (mouth open)
    for t in TAGS:
        others = [n for n in CATS if not n.endswith(t)]
        shut = BODY + others + [f"cat_mouth.{t}"]
        SHOTS.append((f"cat_{t}_{f}", "cat_aim", f, [BASE + 4 * i for i in (0, 1, 2, 4, 5)],
                      [shut] + [BODY + others] * 4))
