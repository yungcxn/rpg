# the wolf's level 1 of the body sets on review: his accepted rig and kit, the idle in 8 frames.
# agent/scratch/bodies/make.sh wolf a1, then wolf/one.py; levels 2 and 3 are drawn parts: wolf/draw.py
import importlib.util
import os

os.environ["KITS_LV"] = "1"
HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("kits", os.path.join(HERE, "../wolf/kits.py"))
K = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(K)

if os.environ.get("LV", "1") != "1":
    raise SystemExit("levels 2 and 3 are drawn: agent/scratch/bodies/wolf/draw.py")
CELL, GROUND, TILT, BONES, MARKS = K.CELL, K.GROUND, K.TILT, K.BONES, K.MARKS
PARTS = list(K.PARTS)
WELD = dict(K.WELD)
IDLE = K.W.IDLE
ACTIONS = {"idle": K.ACTIONS["idle"]}
TICKS = [IDLE + t for t in (0, 8, 15, 23, 30, 38, 45, 52)]


def hidden(facing):
    flank = K.FLANK if facing == "down" else []
    return flank + (K.EYES if facing == "down" else K.PATCHES)


SHOTS = [(f"idle_{f}", "idle", f, TICKS, hidden(f)) for f in ("down", "right")]
