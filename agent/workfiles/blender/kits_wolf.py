import importlib.util
import os

_spec = importlib.util.spec_from_file_location(
    "wolf", os.path.join(os.path.dirname(os.path.abspath(__file__)), "wolf.py"))
W = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(W)

LV = int(os.environ.get("KITS_LV", "1"))
CELL, GROUND, TILT, BONES = W.CELL, W.GROUND, W.TILT, W.BONES
MARKS = W.MARKS
SCALE = 1.08
CLAW, FANG = 1.5, 1.4
DROP = {"shoulder", "mane_spike5", "mane_spike6"}

LEVEL_1 = {"wolf_ruff_umber": "wolf_l1_fur", "wolf_fur_umber": "wolf_l1_fur",
           "wolf_tip_umber": "wolf_l1_tip", "wolf_eye": "wolf_l1_eye", "spike": "wolf_l1_spike",
           "wolf_scar": "wolf_l1_scar"}


def dusk(lv):
    k = f"wolf_dusk{lv}"
    return {"wolf_ruff_umber": f"{k}_fur", "wolf_fur_umber": f"{k}_fur",
            "wolf_tip_umber": f"{k}_tip", "spike": f"{k}_tip", "mane": f"{k}_tip",
            "wolf_eye": f"{k}_eye", "wolf_scar": f"{k}_scar", "bone": f"{k}_bone",
            "wolf_brown_umber": f"{k}_muzzle", "snout": f"{k}_muzzle",
            "wolf_paw_umber": f"{k}_paw", "gash": f"{k}_gash"}


SWAP = LEVEL_1 if LV == 1 else dusk(LV)

PARTS = []
for name, bone, shape, size, at, rot, mat, shade in W.PARTS:
    if name in DROP or any(name.startswith(d) for d in DROP if d != "mane"):
        continue
    mat = SWAP.get(mat, mat)
    if name.startswith("claw"):
        size = (size[0] * 1.3, size[1], size[2] * CLAW)
        at = (at[0], at[1], at[2] - 0.5 * (CLAW - 1))
        if LV >= 2:
            mat = SWAP["bone"]
    if name.startswith("fang"):
        size = (size[0], size[1], size[2] * FANG)
    if name.startswith("eye"):
        size = (size[0] * 1.35, size[1], size[2] * 1.5)
    PARTS.append((name, bone, shape, size, at, rot, mat, shade))


def part(name, bone, shape, size, at, mat, rot=(0, 0, 0), shade=None):
    PARTS.append((name, bone, shape, size, at, rot, SWAP.get(mat, mat), shade))


def pair(name, bone, shape, size, at, mat, rot=(0, 0, 0), shade=None):
    sided = any(b[0] == f"{bone}.L" for b in BONES)
    left, right = (f"{bone}.L", f"{bone}.R") if sided else (bone, bone)
    flipped = None if shade is None else (-shade[0], shade[1], shade[2])
    part(f"{name}.L", left, shape, size, at, mat, rot, shade)
    part(f"{name}.R", right, shape, size, (-at[0], at[1], at[2]), mat,
         (rot[0], -rot[1], -rot[2]), flipped)


MANE = (0, 1.0, 17.0)
for i, (y, z, rx) in enumerate([(2.2, 19.6, 55), (2.8, 17.6, 65), (3.0, 15.2, 75),
                                (2.6, 13.2, 85)]):
    part(f"ridge{i}", "spine", "cone", (1.5, 1.5, 3.4), (0, y, z), "spike", (rx, 0, 0), MANE)
for i, (x, y, z, rx, ry) in enumerate([(-3.4, 2.4, 21.8, 30, -30), (3.4, 2.4, 21.8, 30, 30)]):
    part(f"tall{i}", "spine", "cone", (1.7, 1.7, 3.8), (x, y, z), "spike", (rx, ry, 0), MANE)


def flank_x(y, z):
    rest = 1 - ((y + 0.2) / 4.0) ** 2 - ((z - 16.0) / 4.6) ** 2
    return 5.8 * max(rest, 0.0) ** 0.5 - 0.1


for i, (y, z) in enumerate([(-1.4, 16.8), (0.2, 16.2), (1.8, 15.6)]):
    pair(f"slash{i}", "spine", "box", (0.3, 0.3, 2.4), (flank_x(y, z), y, z), "wolf_scar",
         (30, 0, 0))
if LV >= 2:
    for i, (y, z, rx) in enumerate([(2.6, 18.6, 62), (3.0, 16.4, 72), (2.9, 14.2, 82)]):
        part(f"rag{i}", "spine", "cone", (0.9, 0.9, 2.6), (0.6 * (-1) ** i, y, z), "spike",
             (rx, 0, 0), MANE)
    pair("elbow_tuft", "forearm", "cone", (0.9, 0.9, 2.2), (7.6, 0.4, 12.8), "spike",
         (150, 0, 0))
    pair("thigh_tuft", "thigh", "cone", (1.0, 1.0, 2.2), (3.4, 1.4, 7.4), "spike",
         (140, 0, 0))
if LV >= 3:
    for i, (x, y, z, rx, ry) in enumerate([(-2.2, 2.0, 21.0, 40, -24), (2.2, 2.0, 21.0, 40, 24),
                                           (-1.0, 2.8, 20.2, 50, -10), (1.0, 2.8, 20.2, 50, 10)]):
        part(f"hackle{i}", "spine", "cone", (0.9, 0.9, 2.6), (x, y, z), "spike", (rx, ry, 0),
             MANE)
    pair("gash", "spine", "box", (0.3, 0.3, 3.2), (flank_x(-2.6, 16.0), -2.6, 16.0), "gash", (40, 0, 0))

# the drawn face (agent/workfiles/art/werewolf/face_down_<n>.txt) has its own eyes: facing down the
# render's eye slits give way to fur patches of the same size (shown only there)
pair("eyefur", "head", "sphere", (0.85 * 1.35, 0.4, 0.6 * 1.5), (2.1, -3.3, 25.5), "wolf_fur_umber",
     shade=W.HEAD)

HUNCH = {1: (0, 0), 2: (3, -2), 3: (7, -5)}[LV]


def shaped(p):
    p = dict(p)
    p["grow"] = ("scale", SCALE)
    if HUNCH[0]:
        pv = p.get("pivot", (0, 0, 0))
        nk = p.get("neck", (0, 0, 0))
        p["pivot"] = (pv[0] + HUNCH[0], pv[1], pv[2])
        p["neck"] = (nk[0] + HUNCH[1], nk[1], nk[2])
    return p


ACTIONS = {n: [(t, shaped(p)) for t, p in keys] for n, keys in W.ACTIONS.items()}
FLANK = [name for name, *_ in PARTS if name.startswith(("slash", "gash"))]
ELBOWS = [name for name, *_ in PARTS if name.startswith("elbow_tuft")]
EYES = [name for name, *_ in PARTS if name.startswith("eye.")]
PATCHES = [name for name, *_ in PARTS if name.startswith("eyefur")]
EVERY = [name for name, *_ in PARTS]


def hidden_parts(shot, facing):
    if shot == "wolf_blank":
        return EVERY
    howl = shot.startswith("wolf_howl")
    drawn = facing == "down" and not shot.startswith(("wolf_howl", "wolf_pounce", "wolf_morph"))
    flank = FLANK + (ELBOWS if howl else []) if facing in ("down", "up") else []
    return flank + (EYES if drawn else PATCHES)


SHOTS = [(shot, action, facing, ticks, hidden_parts(shot, facing))
         for shot, action, facing, ticks, _ in W.SHOTS]
WELD = dict(W.WELD)
for name in ("mane", "skull"):
    WELD[name] = "torso"
for side in ("L", "R"):
    WELD[f"forearm.{side}"] = "torso"
