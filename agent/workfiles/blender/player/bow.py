# Ebur (kb/design/weapons.txt Ebur): a bow of ivory that turns into a bow of light over 3
# levels. Each facing holds its own bow on the spine where the fists meet it at full draw (a top
# down read, the references' way): facing the side upright before the face, facing down flat at
# the waist with the arrow down the screen, facing up flat over the head with the arrow up. The
# string is a cord per draw (brace, half, full), the nock at the right hand. BOW_LOOK picks a
# concept line: grip (light grows from the grip out), tips (from the tips in), vein (a light
# vein in the ivory); BOW_LIGHT warm or cold.
import importlib.util
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
_spec = importlib.util.spec_from_file_location("player", os.path.join(HERE, "rig.py"))
P = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(P)
import shapes as S  # noqa: E402

CELL, GROUND, TILT = P.CELL, P.GROUND, P.TILT
BONES = list(P.BONES)
WELD = dict(P.WELD)
MARKS = dict(P.MARKS)

LINE = os.environ.get("BOW_LOOK", "grip")
LIGHT = "light_" + os.environ.get("BOW_LIGHT", "cold")

HALF = 9.5
DEPTH = 3.0
DRAWS = {"brace": 2.0, "half": 3.6, "full": 5.2}
SEGMENTS = 6
ARROW_AHEAD = 2.8


def vec(env, default):
    return tuple(float(v) for v in os.environ.get(env, default).split(","))


# per facing: the grip, the limbs' axis, the arrow's way (rest space, facing -y, z up)
HOLDS = {
    "right": (vec("SIDE_G", "1.0,-7.4,8.2"), (0, 0, 1), (0, -1, 0)),
    "down": (vec("DOWN_G", "0.6,-4.4,4.6"), (1, 0, 0), S.unit((0, -0.35, -1))),
    "up": (vec("UP_G", "0.6,-1.0,22.5"), (1, 0, 0), S.unit((0, -0.35, 1))),
}
BONES.append(("bow", "spine", (0, 0, 8), (0, -1, 8)))


def limb_point(hold, t):
    # t in -1..1 along the bow (0 the grip): the limbs sweep back to the archer, the tips curl
    # forward again (a recurve)
    grip, limb, ahead = hold
    a = abs(t)
    back = DEPTH * a * a - (0.7 * max(0.0, a - 0.8) / 0.2) ** 2 * 0.6
    return S.add(grip, S.mul(limb, HALF * t), S.mul(ahead, -back))


def lit(level, t):
    a = abs(t)
    if level == 1:
        return False
    if level == 3:
        return a > 0.12
    if LINE == "grip":
        return 0.12 < a < 0.6
    if LINE == "tips":
        return a > 0.65
    return False


def build(level, facing):
    tag = f"l{level}_{facing}"
    hold = HOLDS[facing]
    grip, limb, ahead = hold
    for i in range(SEGMENTS * 2):
        t0 = -1 + i / SEGMENTS
        t1 = t0 + 1 / SEGMENTS
        a, b = limb_point(hold, t0), limb_point(hold, t1)
        mid = (t0 + t1) / 2
        r = 0.62 if abs(mid) < 0.8 else 0.5
        S.rod(f"bow_limb{i}.{tag}", "bow", a, b, r, LIGHT if lit(level, mid) else "ivory")
        if LINE == "vein" and level == 2 and 0.15 < abs(mid) < 0.9:
            front = S.mul(ahead, 0.35)
            S.rod(f"bow_vein{i}.{tag}", "bow", S.add(a, front), S.add(b, front), 0.3, LIGHT)
    S.rod(f"bow_grip.{tag}", "bow", S.add(grip, S.mul(limb, -1.0)), S.add(grip, limb), 0.8,
          "ivory_grip")
    if facing == "up":
        # the raised fists show on the bow over the head (the arms hide behind it)
        S.part(f"bow_fist.{tag}", "bow", "sphere", (0.9, 0.9, 0.9), grip, "skin")
    string = LIGHT if level == 3 else "bow_string"
    for name, d in DRAWS.items():
        nock = S.add(grip, S.mul(ahead, -d))
        for end in (-1, 1):
            S.rod(f"bow_string_{name}{end + 1}.{tag}", "bow", limb_point(hold, end), nock, 0.28,
                  string)
        tip = S.add(grip, S.mul(ahead, ARROW_AHEAD))
        S.rod(f"arrow_{name}.{tag}", "bow", nock, tip, 0.3,
              "arrow_light" if level == 3 else "arrow_shaft")
        S.rod(f"arrow_head_{name}.{tag}", "bow", tip, S.add(tip, ahead), 0.55,
              "arrow_light" if level > 1 else "arrow_head", "cone")
        S.rod(f"arrow_fletch_{name}.{tag}", "bow", nock, S.add(nock, ahead), 0.5,
              "arrow_light" if level == 3 else "arrow_fletch")
        if facing == "up":
            S.part(f"arrow_fist_{name}.{tag}", "bow", "sphere", (0.8, 0.8, 0.8), nock, "skin")
    return tag


FACINGS = ("right", "down", "up")
TAGS = {(level, f): build(level, f) for level in (1, 2, 3) for f in FACINGS}
PARTS = list(P.PARTS) + S.PARTS
BOW = {t: [n for n, *_ in PARTS if n.startswith(("bow_", "arrow_")) and n.endswith("." + t)]
       for t in TAGS.values()}
ALL_BOW = [n for names in BOW.values() for n in names]

D = dict
pose = P.pose
HEAD = P.HEAD

# the draw: the left arm out to the grip, the right hand back on the string; legs braced
LEGS = D(thigh_L=(-14, 0, 0), shin_L=(10, 0, 0), thigh_R=(10, 0, 0), shin_R=(6, 0, 0))
BRACE = D(LEGS, upperarm_L=(-80, 0, -18), forearm_L=(-6, 0, 0),
          upperarm_R=(-70, 0, 34), forearm_R=(-40, 0, 20))
HALFDRAW = dict(BRACE, upperarm_R=(-74, 0, 44), forearm_R=(-90, 0, 30), spine=(0, 0, 4))
FULL = dict(BRACE, upperarm_R=(-78, 0, 54), forearm_R=(-130, 0, 30), spine=(0, 0, 8),
            cape=(4, 0, 0))
LOOSE = dict(FULL, upperarm_R=(-70, 0, 40), forearm_R=(-60, 0, 50), spine=(-4, 0, 6),
             cape=(10, 0, 0))


def full_pose(d):
    p = pose()
    for b, *_ in BONES:
        p.setdefault(b, (0, 0, 0))
    p.update({k.replace("_L", ".L").replace("_R", ".R"): v for k, v in d.items()})
    return p


BASE = 64000
FRAMES = [BRACE, HALFDRAW, FULL, FULL, LOOSE]
STRINGS = ["brace", "half", "full", "full", "brace"]
ARROW = [True, True, True, True, False]
TICKS = [BASE + 4 * k for k in range(len(FRAMES))]
# facing up the arms rise to the bow over the head
RAISE = D(upperarm_L=(-165, 0, -14), forearm_L=(-10, 0, 0), upperarm_R=(-165, 0, 14),
          forearm_R=(-20, 0, 0))
UP_FRAMES = [dict(f, **RAISE) for f in FRAMES]
UP = 64100
ACTIONS = {
    "bow_draw": [(tk, full_pose(f)) for tk, f in zip(TICKS, FRAMES)],
    "bow_draw_up": [(UP + tk - BASE, full_pose(f)) for tk, f in zip(TICKS, UP_FRAMES)],
}


def hidden(tag, k):
    keep = STRINGS[k]
    drop = [n for n in ALL_BOW if not n.endswith("." + tag)]
    drop += [n for n in BOW[tag] if n.startswith("bow_string_") and keep not in n]
    drop += [n for n in BOW[tag] if n.startswith("arrow_") and (
        not ARROW[k] or f"_{keep}." not in n)]
    return HEAD + drop


LIGHTS = ("light_cold", "light_warm", "arrow_light")
LIT_PARTS = {n for n, _b, _s, _z, _a, _r, mat, _h in PARTS if mat in LIGHTS}
EVERYTHING = [n for n, *_ in PARTS]

SHOTS = []
for (level, f), tag in TAGS.items():
    # the light parts alone (a mask the halo grows from)
    action, ticks = ("bow_draw_up", [UP + t - BASE for t in TICKS]) if f == "up" else (
        "bow_draw", TICKS)
    SHOTS.append((f"glow_l{level}_{f}", action, f, ticks,
                  [sorted(set(hidden(tag, k)) | (set(EVERYTHING) - LIT_PARTS))
                   for k in range(len(FRAMES))]))
    action, ticks = ("bow_draw_up", [UP + t - BASE for t in TICKS]) if f == "up" else (
        "bow_draw", TICKS)
    SHOTS.append((f"bow_l{level}_{f}", action, f, ticks,
                  [hidden(tag, k) for k in range(len(FRAMES))]))
