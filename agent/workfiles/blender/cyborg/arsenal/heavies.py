import importlib.util
import os

_spec = importlib.util.spec_from_file_location(
    "base", os.path.join(os.path.dirname(os.path.abspath(__file__)), "base.py"))
B = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(B)
K, D = B.K, B.D


# lean = pivot, turn = spine; limbs as seen from the ground (0 hangs down, minus is ahead, -90
# level, -180 over the head), each second number the bend of its lower half. the strips set the
# lowest px on the grass (heavies/stage.zig), so z only has to keep the feet off the cell's edge
def at(lean, turn, legs, right, left, cape=10, low=0, z=0.0, bend=0):
    back, back_shin, front, front_shin = legs
    return D(pivot=(lean, 0, 0), spine=(bend, turn, 0), thigh_L=(back - lean, 0, 0),
             shin_L=(back_shin, 0, 0), thigh_R=(front - lean, 0, 0), shin_R=(front_shin, 0, 0),
             upperarm_R=(right[0] - lean - bend, 0, 6), forearm_R=(right[1], 0, 0),
             upperarm_L=(left[0] - lean - bend, 0, -8), forearm_L=(left[1], 0, 0),
             cape=(cape, 0, 0), cape_low=(low, 0, 0), root=("loc", 0, 0, z))


EASY = (14, 4, -14, 6)
WIDE = (40, 6, -40, 30)
LUNGE = (62, 0, -62, 56)
LOW = (30, 90, -70, 70)

SAW = [
    at(-10, 40, WIDE, (60, -20), (-60, -40), -10),
    at(6, -10, WIDE, (-60, -10), (50, -50), 24, 10),
    at(34, -34, LUNGE, (-92, 0), (50, -50), 50, 20),
    at(44, -44, LUNGE, (-84, 0), (-60, -40), 60, 30),
    at(30, -24, (70, 4, -30, 50), (-104, 0), (-90, -10), 44, 30),
    at(-34, 10, (-20, 10, -70, 6), (-140, 0), (70, -10), -40, -20, 1.0),
    at(20, 10, (50, 20, -50, 70), (-10, -30), (60, -30), 40, 20),
]
BREATH = [
    at(-16, -16, EASY, (-50, -110), (-50, -100), -8),
    at(-20, -20, EASY, (-46, -120), (-46, -110), -14, -6),
    at(34, 50, LOW, (70, 0), (-50, -50), -20, -10),
    at(4, 0, WIDE, (-90, 0), (70, -20), 70, 40),
    at(34, -40, LUNGE, (-96, 0), (80, -10), 66, 40),
    at(44, -70, (74, 0, -50, 70), (-60, 0), (100, 0), 40, 30),
    at(-26, -20, (10, 10, -56, 6), (-130, -10), (50, -40), -30, -20),
]
PLANT = [
    at(34, 10, LOW, (60, -20), (50, -40), 0),
    at(-14, 10, (30, 20, -10, 70), (-180, 0), (-170, 0), 40, 30, 1.0),
    at(10, 0, (-60, 100, -80, 110), (-170, -10), (-160, -10), -50, -40, 1.0),
    at(50, 0, (80, 50, 30, 80), (-60, 0), (-50, 0), 90, 60, 1.0),
    at(30, 0, LOW, (-60, 0), (-56, 0), 50, 40, 0.0, 10),
    at(24, 50, LOW, (-20, -40), (-90, 0), 14, 10, 0.0, 6),
    at(34, -50, LOW, (-90, 0), (-30, -40), 40, 24, 0.0, 10),
    at(-16, -10, WIDE, (-160, 0), (60, -30), -30, -10),
]
STORE = [
    at(20, 50, LUNGE, (60, 0), (-60, -40), -10),
    at(36, -50, LUNGE, (-70, 0), (80, -20), 60, 30),
    at(-6, 40, (20, 60, -10, 6), (-190, 0), (80, -10), 40, 30, 0.6),
    at(50, -40, LOW, (-40, 0), (90, -20), 60, 40),
    at(-4, 10, EASY, (-30, -80), (10, -20), 6),
    at(8, 24, EASY, (-24, -96), (-50, -80), 0),
    at(-4, 10, EASY, (-26, -84), (14, -20), 60, 40),
]
SMEAR = [
    at(-24, 46, (10, 30, -50, 10), (-200, -20), (-70, -30), -20, -10),
    at(-32, 56, (4, 40, -60, 10), (-220, -20), (-80, -30), -30, -20),
    at(50, -50, LUNGE, (-50, 0), (90, -10), 80, 50),
    at(44, -40, LUNGE, (-30, 0), (70, -20), 50, 30),
    at(-2, 0, WIDE, (0, -30), (-94, 0), 10),
]
BEHIND = [
    at(46, 10, (70, 20, -60, 60), (70, 0), (-60, -50), 60, 40),
    at(-56, 16, (-66, 70, -84, 0), (20, 0), (40, 0), -50, -30, -1.0),
    at(-64, 6, (-60, 80, -88, 0), (40, 0), (50, 0), -60, -40, -1.4),
    at(40, 60, LOW, (70, 0), (-50, -50), -40, -30),
    at(20, -10, LUNGE, (-80, 0), (50, -30), 50, 40),
    at(-20, -40, (30, 0, -20, 0), (-170, 0), (70, -20), 70, 50, 1.4),
    at(-14, -30, EASY, (-180, 0), (50, -30), 10),
]
LEFT = [
    at(-6, 48, WIDE, (70, -70), (-70, -30), -10),
    at(42, -44, LUNGE, (-92, 0), (70, -20), 64, 34),
    at(-12, -10, WIDE, (-90, 0), (30, -40), -14, -6),
    at(10, -20, WIDE, (-90, 0), (40, -40), 16, 8),
    at(-34, -10, (14, 20, -92, 10), (-90, 0), (-90, 0), -10),
    at(-52, 10, (-4, 40, -100, 0), (-84, 0), (-80, 0), 20, 10),
    at(-10, 60, WIDE, (90, 0), (-60, -30), 60, 40),
]
MATCH = [
    at(4, 24, WIDE, (-90, 0), (-130, -50), -6),
    at(14, 0, WIDE, (-90, 0), (-100, 0), 10, 4),
    at(24, -30, WIDE, (-70, 0), (-120, 0), 40, 20),
    at(-26, -46, (10, 30, -50, 10), (-60, -20), (-200, 0), -24, -10),
    at(50, 50, LUNGE, (80, 0), (-50, 0), 80, 50),
    at(42, 40, LUNGE, (60, -10), (-34, 0), 50, 30),
    at(-4, 10, EASY, (20, -20), (-70, -20), 10),
]

POSES = {
    "hv_saw": SAW, "hv_breath": BREATH, "hv_planted": PLANT, "hv_stored": STORE,
    "hv_smear": SMEAR, "hv_behind": BEHIND, "hv_left": LEFT, "hv_match": MATCH,
    "hv_turn": [BREATH[2], BREATH[3], BEHIND[3], STORE[3], dict(K.SET)],
}

_made = B.shots(POSES)
_ticks = next(s[3] for s in _made["SHOTS"] if s[0] == "hv_turn")
_made["SHOTS"] += [("hv_front", "hv_turn", "down", _ticks, list(B.I.HEAD)),
                   ("hv_back", "hv_turn", "up", _ticks, list(B.I.HEAD))]
globals().update(_made)
