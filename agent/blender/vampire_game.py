# the vampire's in-game shots on kits_vampire.py's rig (look h, the red collar): idle, walk and
# the flare per facing (vampire.py's poses), the hunch facing down for the change, in the
# look KITS_VLOOK names (cold: the unlit noble, dusk: the violet layer the night dithers over
# it). export:
#   KITS_VLOOK=cold blender -b --factory-startup -P agent/blender/export.py --
#   agent/blender/vampire_game.py <scratch>/vampire_cold.tri

import importlib.util
import os

_here = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("kits_vampire",
                                               os.path.join(_here, "kits_vampire.py"))
K = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(K)
V = K.V

CELL, GROUND, TILT, BONES, PARTS = K.CELL, K.GROUND, K.TILT, K.BONES, K.PARTS
MARKS = {"face": "face"}
ACTIONS = dict(K.ACTIONS)

SHOTS = list(V.SHOTS)
SHOTS.append(("vamp_hunch_down", "sig", "down", [V.SIG], V.HIDDEN + V.WINGS))
