# the scroll's casting bodies (kb/design/combat.txt magic round 3: concept a, read aloud): the roll
# opened across the chest, read held up near the chin, the paper flaring as the spell leaves it,
# then rolled up again; never a pointed weapon. CAST_SCROLL=fire|thunder|hands: the red wax seal,
# the blue cord or the glove's red cuff band, and the flare's color. The drawn heads are pasted at the neck by the sheet spec
# (agent/workfiles/art/player/cast.txt), so the faces are the player's own.
import importlib.util
import os

_spec = importlib.util.spec_from_file_location(
    "player", os.path.join(os.path.dirname(os.path.abspath(__file__)), "rig.py"))
P = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(P)

SCROLL = os.environ.get("CAST_SCROLL", "fire")
LIT = {"fire": "flash", "thunder": "spark_cold", "hands": "puff"}[SCROLL]

CELL, GROUND, TILT = P.CELL, P.GROUND, P.TILT
BONES = list(P.BONES) + [("sheet", "spine", (0, -3.4, 7.0), (0, -3.4, 8.0))]
PARTS = list(P.PARTS)
WELD = P.WELD
# the head is the drawn one, pasted at the neck: the 3d head and hair stay hidden (as player/rig.py)
MARKS = P.MARKS


def part(name, bone, shape, size, at, mat, rot=(0, 0, 0)):
    PARTS.append((name, bone, shape, size, at, rot, mat, None))


# the roll in the right hand, lying across; fire's a red wax seal, thunder's a blue cord, the
# hands scroll's a red band
part("roll", "hand.R", "cylinder", (0.7, 0.7, 2.4), (-4.4, -0.9, 4.4), "paper", (0, 90, 0))
if SCROLL == "fire":
    part("seal", "hand.R", "sphere", (0.55, 0.45, 0.55), (-4.4, -1.6, 4.4), "paint_red")
else:
    cord = "paint_blue" if SCROLL == "thunder" else "paint_red"
    part("seal", "hand.R", "cylinder", (0.78, 0.78, 0.3), (-4.4, -0.9, 4.4), cord, (0, 90, 0))
# the open sheet between the hands, turned a little to the viewer so a side view shows its face
part("sheet", "sheet", "box", (3.2, 0.2, 2.2), (0, -3.4, 7.0), "paper", (0, 0, 30))
part("sheet_lit", "sheet", "box", (3.2, 0.2, 2.2), (0, -3.4, 7.0), LIT, (0, 0, 30))

pose = P.pose
HEAD = P.HEAD
ROLLED = ["sheet", "sheet_lit"] + HEAD
OPEN = ["roll", "seal", "sheet_lit"] + HEAD
LIT_OPEN = ["roll", "seal", "sheet"] + HEAD


def D(**kw):
    return kw


HOLD = D(sheet=("scale", 0.01), upperarm_L=(-40, 0, -12), upperarm_R=(-40, 0, 12),
         forearm_L=(-70, 0, 20), forearm_R=(-70, 0, -20))
READ = D(sheet=("scale", 1.0), upperarm_L=(-62, 0, -14), upperarm_R=(-62, 0, 14),
         forearm_L=(-72, 0, 22), forearm_R=(-72, 0, -22), neck=(6, 0, 0), spine=(4, 0, 0),
         root=("loc", 0, 0, -0.2))
FLARE = dict(READ, neck=(-10, 0, 0), spine=(-8, 0, 0), root=("loc", 0, 0, 0.8),
             cape=(-22, 0, 0), upperarm_L=(-76, 0, -20), upperarm_R=(-76, 0, 20))
FLARE2 = dict(FLARE, root=("loc", 0, 0, 0.4), cape=(-12, 0, 0))
SETTLE = dict(HOLD, cape=(-6, 0, 0))

FRAMES = [HOLD, READ, FLARE, FLARE2, SETTLE]
HIDDEN = [ROLLED, OPEN, LIT_OPEN, LIT_OPEN, ROLLED]
STEP = 6
BASE = 40000
TICKS = [BASE + STEP * k for k in range(len(FRAMES))]
ACTIONS = {"read": [(tk, pose(**f)) for tk, f in zip(TICKS, FRAMES)]}
SHOTS = [(f"read_{facing}", "read", facing, TICKS, HIDDEN)
         for facing in ("down", "right", "up", "left")]
