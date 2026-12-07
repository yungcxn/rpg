# the cyborg's in-game shots (idle, walk, dash, hurt per facing) on cyborg.py's rig: the
# poses of the user's picks (the player's walk and hurt keys, kits_cyborg.py's afterimage dash
# body) exported on a 64x48 cell, cut per strip by agent/workfiles/art/cyborg/sheet.txt (32x48 cells, the
# dash 48x48). left mirrors right in the game. export:
#   blender -b --factory-startup -P agent/workfiles/blender/export.py -- agent/workfiles/blender/cyborg_game.py
#   <scratch>/cyborg_game.tri

import importlib.util
import os

_here = os.path.dirname(os.path.abspath(__file__))


def load(name):
    spec = importlib.util.spec_from_file_location(name, os.path.join(_here, name + ".py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


K = load("kits_cyborg")
C, P = K.C, K.C.P

CELL = (64, 48)
GROUND = (32.0, 46.0)
TILT = C.TILT
PARTS = C.PARTS
BONES = C.BONES
MARKS = {"neck": C.MARKS["neck"]}
HEAD = K.HEAD
NAMES = {b for b, *_ in BONES}

# the kit dash keys used: the crouch, two leaning strides, the skid
DASH_KEYS = (0, 1, 2, 7)
DASH_STEP = 6
DASH = 36000
WALK = P.WALK
HURT = P.HURT


def own(poses):
    return {b: v for b, v in poses.items() if b in NAMES}


ACTIONS = {
    "idle": C.ACTIONS["idle"],
    "idle_side": C.ACTIONS["idle_side"],
    "walk": [(t, own(p)) for t, p in P.ACTIONS["walk"]],
    "walk_side": [(t, own(dict(p, upperarm_R=C.SIDE["upperarm_R"], forearm_R=C.SIDE["forearm_R"])))
                  for t, p in P.ACTIONS["walk"]],
    "hurt": [(t, own(p)) for t, p in P.ACTIONS["hurt"]],
    "hunch": [(t, own(p)) for t, p in P.ACTIONS["hunch"]],
    "dash": [(DASH + DASH_STEP * i, K.pose(**K.DASH[k])) for i, k in enumerate(DASH_KEYS)],
}

SHOTS = []
for f in ("down", "up", "right"):
    idle = "idle_side" if f == "right" else "idle"
    at = C.IDLE_SIDE if f == "right" else C.IDLE
    SHOTS.append((f"cyborg_idle_{f}", idle, f, [at, at + 40], HEAD))
    walk = "walk_side" if f == "right" else "walk"
    SHOTS.append((f"cyborg_walk_{f}", walk, f, [WALK + 8 * i for i in range(6)], HEAD))
    SHOTS.append((f"cyborg_dash_{f}", "dash", f,
                  [DASH + DASH_STEP * i for i in range(len(DASH_KEYS))], HEAD))
    SHOTS.append((f"cyborg_hurt_{f}", "hurt", f, [HURT], HEAD))
SHOTS.append(("cyborg_hunch", "hunch", "down", [P.MORPH + 10], HEAD))
SHOTS.append(("cyborg_stand", "hunch", "down", [P.MORPH], HEAD))
