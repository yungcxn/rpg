# casting concepts (kb/design.txt magic round 2): three ways to read a scroll, never a pointed
# weapon. A read aloud: the roll opened across the chest, the head dips to read, the paper flares
# and the head snaps up. B toss and conduct: the roll tossed up floats open over the head while
# both arms frame it, then drops back. C break the seal: a crouch, both hands twist the roll at
# the chest, then it goes up overhead and bursts open. CAST_SCROLL=fire|thunder: the seal or cord
# and the flare's color.
import importlib.util
import os

_spec = importlib.util.spec_from_file_location(
    "player", os.path.join(os.path.dirname(os.path.abspath(__file__)), "player.py"))
P = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(P)

SCROLL = os.environ.get("CAST_SCROLL", "fire")
LIT = "flash" if SCROLL == "fire" else "spark_cold"

CELL, GROUND, TILT = (32, 40), (16.0, 37.0), P.TILT
BONES = list(P.BONES) + [
    ("sheet", "spine", (0, -3.4, 6.4), (0, -3.4, 7.4)),
    ("float", "root", (0, -1.0, 22.0), (0, -1.0, 23.0)),
]
PARTS = list(P.PARTS)
WELD = P.WELD
MARKS = {"neck": "neck"}


def part(name, bone, shape, size, at, mat, rot=(0, 0, 0)):
    PARTS.append((name, bone, shape, size, at, rot, mat, None))


# the roll in the right hand, lying across; fire's a red wax seal, thunder's a blue cord
part("roll", "hand.R", "cylinder", (0.7, 0.7, 2.4), (-4.4, -0.9, 4.4), "paper", (0, 90, 0))
if SCROLL == "fire":
    part("seal", "hand.R", "sphere", (0.55, 0.45, 0.55), (-4.4, -1.6, 4.4), "paint_red")
else:
    part("seal", "hand.R", "cylinder", (0.78, 0.78, 0.3), (-4.4, -0.9, 4.4), "paint_blue",
         (0, 90, 0))
part("sheet", "sheet", "box", (3.4, 0.2, 2.3), (0, -3.4, 6.4), "paper", (0, 0, 30))
part("sheet_lit", "sheet", "box", (3.4, 0.2, 2.3), (0, -3.4, 6.4), LIT, (0, 0, 30))
# the floating page crossed with its twin turned a quarter: from every side a face of paper
part("float", "float", "box", (3.6, 0.2, 2.6), (0, -1.0, 22.0), "paper")
part("float_x", "float", "box", (0.2, 3.6, 2.6), (0, -1.0, 22.0), "paper")
part("float_lit", "float", "box", (3.6, 0.2, 2.6), (0, -1.0, 22.0), LIT)
part("float_lit_x", "float", "box", (0.2, 3.6, 2.6), (0, -1.0, 22.0), LIT)
for end, x in (("l", 3.6), ("r", -3.6)):
    part(f"float_end_{end}", "float", "cylinder", (0.6, 0.6, 2.7), (x, -1.0, 22.0), "paper")

pose = P.pose
PAGES = ["float", "float_x", "float_lit", "float_lit_x", "float_end_l", "float_end_r"]
ROLLED = ["sheet", "sheet_lit"] + PAGES
OPEN_SHEET = ["roll", "seal", "sheet_lit"] + PAGES
LIT_SHEET = ["roll", "seal", "sheet"] + PAGES
FLOATING = ["roll", "seal", "sheet", "sheet_lit", "float_lit", "float_lit_x"]
FLOAT_LIT = ["roll", "seal", "sheet", "sheet_lit", "float", "float_x"]


def D(**kw):
    return kw


HIDE_SHEET = ("scale", 0.01)
STAND = D(sheet=HIDE_SHEET, float=("scale", 0.01))

# A: read aloud
HOLD = D(sheet=HIDE_SHEET, float=("scale", 0.01), upperarm_L=(-40, 0, -12),
         upperarm_R=(-40, 0, 12), forearm_L=(-70, 0, 20), forearm_R=(-70, 0, -20))
OPEN = dict(HOLD, sheet=("scale", 1.0), neck=(16, 0, 0), spine=(6, 0, 0))
OPEN["sheet"] = ("scale", 1.0)
READ = dict(OPEN, neck=(20, 0, 0), root=("loc", 0, 0, -0.3))
FLARE = dict(OPEN, neck=(-14, 0, 0), spine=(-8, 0, 0), root=("loc", 0, 0, 0.8), cape=(-20, 0, 0),
             upperarm_L=(-60, 0, -18), upperarm_R=(-60, 0, 18))
FLARE2 = dict(FLARE, root=("loc", 0, 0, 0.5), cape=(-12, 0, 0))

# B: toss and conduct
COIL = D(sheet=HIDE_SHEET, float=("scale", 0.01), root=("loc", 0, 0, -0.8), pivot=(8, 0, 0),
         upperarm_R=(30, 0, 10), thigh_L=(-14, 0, 0), thigh_R=(-14, 0, 0), shin_L=(24, 0, 0),
         shin_R=(24, 0, 0))
TOSS = D(sheet=HIDE_SHEET, float=("scale", 0.5), root=("loc", 0, 0, 0.6),
         upperarm_R=(-170, 0, 6), forearm_R=(-10, 0, 0), neck=(-12, 0, 0))
FRAME = D(sheet=HIDE_SHEET, float=("scale", 1.0), root=("loc", 0, 0, 0.4), neck=(-16, 0, 0),
          upperarm_L=(-150, 0, -30), upperarm_R=(-150, 0, 30), forearm_L=(-30, 0, 30),
          forearm_R=(-30, 0, -30), cape=(-16, 0, 0))
SPIN = dict(FRAME, float=("scale", 1.05), root=("loc", 0, 0, 0.7))
CATCH = D(sheet=HIDE_SHEET, float=("scale", 0.01), upperarm_R=(-120, 0, 8),
          forearm_R=(-30, 0, 0), neck=(-6, 0, 0))

# C: break the seal
GRIP = D(sheet=HIDE_SHEET, float=("scale", 0.01), root=("loc", 0, 0, -0.7), pivot=(10, 0, 0),
         upperarm_L=(-45, 0, -20), upperarm_R=(-45, 0, 20), forearm_L=(-75, 0, 30),
         forearm_R=(-75, 0, -30), thigh_L=(-16, 0, 0), thigh_R=(-16, 0, 0), shin_L=(28, 0, 0),
         shin_R=(28, 0, 0))
TWIST = dict(GRIP, spine=(4, 0, 18), neck=(10, 0, -10), forearm_R=(-90, 0, -20))
RAISE = D(sheet=HIDE_SHEET, float=("scale", 0.01), root=("loc", 0, 0, 1.0), neck=(-14, 0, 0),
          upperarm_L=(-150, 0, -40), upperarm_R=(-150, 0, 40), forearm_L=(-20, 0, 20),
          forearm_R=(-20, 0, -20), spine=(-6, 0, 0), cape=(-18, 0, 0))
BURST = dict(RAISE, float=("scale", 1.0), root=("loc", 0, 0, 1.3), cape=(-26, 0, 0))
BURST2 = dict(BURST, float=("scale", 1.15), root=("loc", 0, 0, 1.0))

STEP = 6
CONCEPTS = {
    "a": ([STAND, HOLD, OPEN, READ, READ, FLARE, FLARE2, FLARE2, HOLD, STAND],
          [ROLLED, ROLLED, OPEN_SHEET, OPEN_SHEET, OPEN_SHEET, LIT_SHEET, LIT_SHEET, OPEN_SHEET,
           ROLLED, ROLLED]),
    "b": ([STAND, COIL, TOSS, FRAME, SPIN, FRAME, SPIN, CATCH, STAND, STAND],
          [ROLLED, ROLLED, FLOATING, FLOATING, FLOAT_LIT, FLOAT_LIT, FLOATING, ROLLED, ROLLED,
           ROLLED]),
    "c": ([STAND, GRIP, TWIST, TWIST, RAISE, BURST, BURST2, BURST, RAISE, STAND],
          [ROLLED, ROLLED, ROLLED, ROLLED, ROLLED, FLOAT_LIT, FLOAT_LIT, FLOATING, ROLLED,
           ROLLED]),
}
ACTIONS = {}
SHOTS = []
for i, (name, (frames, hidden)) in enumerate(CONCEPTS.items()):
    base = 40000 + 1000 * i
    ticks = [base + STEP * k for k in range(len(frames))]
    ACTIONS[f"cast_{name}"] = [(tk, pose(**f)) for tk, f in zip(ticks, frames)]
    eyes = [h + P.EYES_OPEN for h in hidden]
    for facing in ("down", "right", "up"):
        SHOTS.append((f"cast_{name}_{facing}", f"cast_{name}", facing, ticks, eyes))
