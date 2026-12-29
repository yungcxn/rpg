# the cyborg's in-game shots (idle, walk, dash, hurt per facing) on cyborg/rig.py's rig: the
# poses of the user's picks (the player's walk and hurt keys, cyborg/kits.py's afterimage dash
# body) exported on a 64x48 cell, cut per strip by agent/workfiles/art/cyborg/sheet.txt (32x48 cells, the
# dash 48x48). left mirrors right in the game. export:
#   blender -b --factory-startup -P agent/workfiles/blender/export.py -- agent/workfiles/blender/cyborg/game.py
#   <scratch>/cyborg_game.tri

import importlib.util
import os

_here = os.path.dirname(os.path.abspath(__file__))


def load(name):
    spec = importlib.util.spec_from_file_location(name, os.path.join(_here, name + ".py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


K = load("kits")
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
# the side walk keys on its own ticks: every action keys one timeline (export.py), so two
# actions on the same ticks overwrite each other (the side guard was lost under the walk)
WALK_SIDE = 37000
WALK = P.WALK
HURT = P.HURT


# the guard walking: the upper arm swung by 0.6 of the other arm's stride swing, ahead of the chest,
# and the fist level all the way: swung back past upright both turned a flat side to the eye and the
# shoulder lost its light (two frames of six a pink slab)
GUARD, LEVEL = -28, -104


def side_guard(p):
    up = GUARD + p.get("upperarm.L", (0, 0, 0))[0] * 0.6
    return {"upperarm.R": (up, 0, C.SIDE["upperarm_R"][2]), "forearm.R": (LEVEL - up, 0, 0)}


def own(poses):
    return {b: v for b, v in poses.items() if b in NAMES}


ACTIONS = {
    "idle": C.ACTIONS["idle"],
    "idle_side": C.ACTIONS["idle_side"],
    "walk": [(t, own(p)) for t, p in P.ACTIONS["walk"]],
    # the big arm in the side guard as the idle holds it, swinging a little with the stride (the
    # user 2026-12-08, page b: walking it melted into the legs); keys are bone names (upperarm.R)
    "walk_side": [(t - WALK + WALK_SIDE, own({**p, **side_guard(p)}))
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
    walk, at = ("walk_side", WALK_SIDE) if f == "right" else ("walk", WALK)
    SHOTS.append((f"cyborg_walk_{f}", walk, f, [at + 8 * i for i in range(6)], HEAD))
    SHOTS.append((f"cyborg_dash_{f}", "dash", f,
                  [DASH + DASH_STEP * i for i in range(len(DASH_KEYS))], HEAD))
    SHOTS.append((f"cyborg_hurt_{f}", "hurt", f, [HURT], HEAD))
SHOTS.append(("cyborg_hunch", "hunch", "down", [P.MORPH + 10], HEAD))
SHOTS.append(("cyborg_stand", "hunch", "down", [P.MORPH], HEAD))
