# Kittygun's bag and hud sign (src/game/art/hud.zig weapon_sign): the cat of player/cat.py alone,
# carried like a rifle, nose up and to the right like every sign's tip; the turn's three views
# (full, half, edge) yaw it toward the viewer, so edge on it faces out of the sign.
import importlib.util
import math
import os

from mathutils import Matrix

_spec = importlib.util.spec_from_file_location(
    "cat", os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "player", "cat.py"))
C = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(C)

CELL = (24, 24)
TILT = 0.25
# a sign per level, each its own cat (C.TAGS order), scaled to fill the 16 px cell
SCALES = {"adult_black": 1.2, "young_ginger": 1.45, "kitten_snow": 1.55}
PITCH = 15
YAWS = [0, 50, 85]
HANG = 70

PIVOT = (C.X0, C.Y0 - 5.5, C.Z0 + 0.6)
GROUND = (CELL[0] / 2 - PIVOT[0], CELL[1] / 2 + PIVOT[2] + PIVOT[1] * TILT)

BONES = [("sign", None, PIVOT, (PIVOT[0], PIVOT[1] + 1, PIVOT[2])),
         ("turn", "sign", PIVOT, (PIVOT[0], PIVOT[1] + 1, PIVOT[2]))]
for name, parent, head, tail in C.BONES:
    if name.startswith("cat"):
        BONES.append((name, "turn" if parent == "spine" else parent, head, tail))
PARTS = [p for p in C.PARTS if p[0].startswith("cat")]
WELD = {k: v for k, v in C.WELD.items() if k.startswith("cat")}


def turn(yaw):
    # the nose (rest -y) to the right, tipped up the sign's diagonal, then yawed to the viewer
    r = (Matrix.Rotation(math.radians(-yaw), 3, "Z") @
         Matrix.Rotation(math.radians(-PITCH), 3, "Y") @ Matrix.Rotation(math.radians(90), 3, "Z"))
    return tuple(math.degrees(a) for a in r.to_euler("XYZ"))


ACTIONS = {"sign": []}
SHOTS = []
for level, t in enumerate(C.TAGS):
    ticks = [100 * level + 10 * i for i in range(len(YAWS))]
    for tick, yaw in zip(ticks, YAWS):
        pose = {"sign": ("scale", SCALES[t]), "turn": turn(yaw)}
        for side in ("L", "R"):
            for end in ("f", "h"):
                pose[f"cat_leg_{end}.{side}.{t}"] = (HANG, 0, 0)
        ACTIONS["sign"].append((tick, pose))
    others = [n for n, *_ in PARTS if not n.endswith(t)]
    SHOTS.append((f"sign_{t}", "sign", "down", ticks, others + [f"cat_mouth.{t}"]))
