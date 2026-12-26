# the cyborg's weapons page, the saber's heavies: poses (base.py says how)

import importlib.util
import os

_spec = importlib.util.spec_from_file_location(
    "base", os.path.join(os.path.dirname(os.path.abspath(__file__)), "base.py"))
B = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(B)
K, D, I = B.K, B.D, B.I



# lean = pivot, turn = spine; limbs as seen from the ground (0 hangs down, minus is ahead, -90
# level, -180 over the head), each second number the bend of its lower half
def at(lean, turn, legs, right, left, cape=10, low=0, bend=0, up=0.0):
    back, back_shin, front, front_shin = legs
    return D(pivot=(lean, 0, 0), spine=(bend, turn, 0), thigh_L=(back - lean, 0, 0),
             shin_L=(back_shin, 0, 0), thigh_R=(front - lean, 0, 0), shin_R=(front_shin, 0, 0),
             upperarm_R=(right[0] - lean - bend, 0, 6), forearm_R=(right[1], 0, 0),
             upperarm_L=(left[0] - lean - bend, 0, -8), forearm_L=(left[1], 0, 0),
             cape=(cape, 0, 0), cape_low=(low, 0, 0), root=("loc", 0, 0, up))


EASY = (14, 4, -14, 6)
WIDE = (44, 6, -44, 34)
LUNGE = (64, 0, -62, 58)
LOW = (36, 80, -70, 74)
FLY = (74, 10, 50, 40)

CLEAVE = [
    at(4, 6, WIDE, (50, -20), (-30, -50), 4),
    at(26, 10, LUNGE, (96, 0), (-80, -20), -10, -6, 6),
    at(44, 14, LOW, (116, 0), (-70, -10), -20, -14, 10),
    at(-28, 0, (50, 4, -50, 10), (-206, -10), (-170, -20), 44, 26, -10),
    at(16, -24, LUNGE, (-128, 0), (-110, 0), 66, 40, 8),
    at(40, -36, LUNGE, (-92, 0), (-80, 0), 80, 50, 14),
    at(56, -40, (70, 0, -70, 84), (-56, 0), (-48, 0), 54, 30, 18),
    at(50, -34, (70, 0, -70, 84), (-50, 0), (-40, -10), 14, 6, 16),
    at(-4, 6, WIDE, (-40, -20), (24, -30), -12, -6),
]
RISE = [
    at(34, 16, LOW, (74, 0), (-60, -30), -20, -10, 8),
    at(6, -20, (46, 4, -30, 30), (-70, 0), (60, -10), 40, 26, 4),
    at(-10, -34, (34, 14, 6, 26), (-168, 0), (40, -20), 50, 40, -6),
    at(-20, 0, (30, 80, -50, 96), (-204, -20), (-196, -20), -40, -30, -8),
    at(14, 0, (-20, 110, -76, 112), (-26, 0), (-20, 0), -120, -60, 10),
    at(46, -6, (66, 40, -78, 96), (-30, 0), (-22, 0), -30, 20, 22),
    at(-18, 6, (36, 0, -56, 20), (-74, -40), (-66, -40), 30, 14, -8),
    at(-2, 6, WIDE, (-40, -20), (24, -30), -12, -6),
    at(-34, -10, (-50, 90, -96, 110), (-214, -10), (-196, -20), 70, 50, -10),
    at(104, 0, (150, 70, 118, 60), (-58, 0), (-50, 0), 176, 120, 0, 7.0),
    at(92, -10, (120, 40, 60, 60), (-52, 0), (-44, 0), 140, 90, 6, 5.0),
    at(48, -24, (72, 0, -60, 70), (-46, 0), (-40, 0), 60, 30, 16),
]


# knees to the chest, a boot out in front; the strip turns this one picture by eighths
ROLL = [
    D(pivot=(0, 0, 0), spine=(30, 0, 0), thigh_L=(-60, 0, 0), shin_L=(100, 0, 0),
      thigh_R=(-112, 0, 0), shin_R=(84, 0, 0), upperarm_R=(-130, 0, 4), forearm_R=(0, 0, 0),
      upperarm_L=(-70, 0, -8), forearm_L=(-60, 0, 0), cape=(50, 0, 0), cape_low=(30, 0, 0),
      root=("loc", 0, 0, 0.0)),
]
LEAP = [
    at(30, 10, LOW, (-150, -30), (-110, -30), 10, 0, 10),
    at(40, 0, (84, 10, 40, 70), (-160, 0), (-140, 0), 60, 40, 10),
    at(58, -10, (72, 4, -72, 88), (-70, 0), (60, -10), 90, 60, 18),
    at(-24, 10, (20, 40, -64, 6), (-70, -10), (50, -20), -40, -20, 6),
]
HEW = [
    at(8, 30, WIDE, (70, -10), (40, -40), -8),
    at(34, 44, LOW, (112, 0), (70, -20), -34, -20, 8),
    at(26, -20, LUNGE, (-82, 0), (-74, 0), 72, 40, 6),
    at(44, -24, (76, 0, -56, 66), (-74, 0), (-66, 0), 50, 24, 10),
    at(60, -28, (88, 0, -46, 84), (-70, 0), (-62, 0), 24, 10, 14),
    at(-22, -20, (14, 24, -128, 120), (-84, 0), (-70, -10), 20, 10, 0),
    at(-36, 40, (14, 0, -92, 0), (170, 0), (60, 0), 16, 10, -6),
    at(10, 30, WIDE, (84, 0), (60, 0), 60, 30, 4),
    at(6, -20, EASY, (-30, -30), (24, -40), 6),
    at(36, 20, (-20, 0, -50, 0), (70, 0), (-90, 0), -70, -40, 10),
]
# the turn with the blade held out: side, back, side, front; the zig side mirrors the third
TURN = [
    at(10, 0, (40, 30, -30, 30), (-92, 0), (100, 0), 96, 50, 0),
    at(16, 0, (30, 50, -40, 30), (-92, 0), (110, 0), 110, 60, 0),
]

POSES = {
    "sh_cleave": CLEAVE, "sh_rise": RISE, "sh_roll": ROLL, "sh_leap": LEAP, "sh_hew": HEW,
    "sh_turn": TURN, "arm_sh_turn_down": TURN,
    "arm_sh_turn_up": TURN,
}

made = B.shots(POSES)
made["SHOTS"] = [shot[:2] + (shot[0][12:] if shot[0].startswith("arm_") else shot[2],) + shot[3:]
                 for shot in made["SHOTS"]]
globals().update(made)
