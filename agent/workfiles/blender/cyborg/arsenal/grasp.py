# the cyborg's thrower: the club and the iron foot, the juggler, the launcher: poses (base.py
# says how)

import importlib.util
import os

_spec = importlib.util.spec_from_file_location(
    "base", os.path.join(os.path.dirname(os.path.abspath(__file__)), "base.py"))
B = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(B)
D = B.D


def pose(lean, twist, arm, legs, drop=0.0, off=(30, -50), cape=10, low=0):
    """lean and twist of the body, arm (world angle, bend; -90 ahead, -180 up, 90 behind),
    legs (back thigh, shin, front thigh, shin)"""
    chest = lean * 0.25
    return D(pivot=(lean - chest, 0, 0), spine=(chest, twist, 0),
             upperarm_R=(arm[0] - lean, 0, 4), forearm_R=(arm[1], 0, 0),
             upperarm_L=(off[0] - lean * 0.5, 0, -6), forearm_L=(off[1], 0, 0),
             thigh_L=(legs[0], 0, 0), shin_L=(legs[1], 0, 0),
             thigh_R=(legs[2], 0, 0), shin_R=(legs[3], 0, 0),
             cape=(cape, 0, 0), cape_low=(low, 0, 0), root=("loc", 0, 0, drop * 0.6))


CLUB = [
    pose(40, -36, (-90, -2), (44, 6, -52, 34), -1.6, (50, -20), 50, 20),
    pose(-18, 56, (130, -30), (-6, 60, -48, 14), -2.4, (-90, -20), -30, -10),
    pose(50, -56, (-74, 0), (62, 0, -62, 44), -2.8, (100, -10), 90, 44),
    pose(24, -84, (-120, -40), (50, 30, -46, 60), -3.4, (110, -20), 40, 10),
    pose(-12, 50, (-86, 0), (20, 40, -56, 10), -1.8, (-100, -10), -50, -30),
    pose(56, 40, (40, -10), (20, 60, -60, 84), -4.6, (-60, -50), 10),
    pose(-22, -40, (-164, 0), (30, 0, -16, 4), 0.8, (80, -10), 60, 40),
]
DRAG = [
    pose(38, 36, (56, 0), (56, 4, -46, 44), -2.0, (-80, -50), 30, 10),
    pose(34, 30, (60, -4), (24, 50, -16, 40), -1.2, (-50, -70), 40, 20),
    pose(38, 36, (56, 0), (-44, 44, 54, 8), -2.0, (-20, -80), 30, 10),
    pose(34, 30, (60, -4), (-16, 50, 22, 44), -1.2, (-50, -70), 40, 20),
]
# the turn on one heel: the arm ahead with its catch, the other leg out behind with the iron foot
SOLE = [
    pose(34, -10, (-92, 0), (84, 0, -10, 24), -1.4, (-70, -30), 40, 20),
    pose(28, -10, (-86, 0), (88, 0, -4, 16), -0.8, (-60, -30), 46, 26),
]
# the great foot: knee drawn up, leg thrown high as he leans back, down before him, weight on it
STAMP = [
    pose(-14, 30, (100, -30), (16, 30, -96, 70), -1.0, (-70, -30), -20, -10),
    pose(-40, 26, (120, -20), (20, 14, -128, 0), -0.8, (-100, -20), -40, -20),
    pose(-16, -10, (110, -10), (44, 40, -74, 0), -3.2, (-80, -20), 60, 40),
    pose(4, -20, (70, -20), (40, 56, -66, 20), -3.6, (30, -30), 40, 20),
]
HURL = [
    pose(44, -60, (-108, 0), (60, 0, -54, 30), -1.0, (100, -10), 90, 44),
    pose(30, -70, (-50, -10), (50, 0, -40, 34), -1.6, (80, -20), 50, 10),
]
# the juggler: scoop low, palm up, knee, boot, springs pressed, the leap, the smash, down, beat
JUGGLE = [
    pose(24, 30, (-34, -10), (30, 60, -60, 84), -4.6, (50, -40), 20),
    pose(-12, -30, (-172, 0), (20, 0, -12, 0), 1.6, (60, -10), 50, 30),
    pose(-16, 10, (40, -40), (12, 10, -100, 104), 0.4, (50, -40), 20, 10),
    pose(-40, 10, (80, -10), (4, 14, -122, 0), 0.6, (90, -10), -30, -20),
    pose(14, 40, (60, -60), (34, 90, -70, 100), -6.2, (60, -60), 6),
    pose(-34, 40, (150, -20), (50, 60, -30, 90), 0, (-120, -20), -40, -20),
    pose(54, -50, (-50, 0), (70, 20, 20, 60), 0, (110, -10), 90, 50),
    pose(36, -30, (-30, 0), (40, 60, -66, 90), -5.4, (80, -20), 70, 40),
    pose(-24, 50, (110, -40), (-6, 56, -50, 14), -2.2, (-100, -10), -30, -10),
    pose(46, -56, (-92, 0), (62, 0, -58, 40), -2.4, (100, -10), 90, 44),
]
UNDER = [
    pose(-8, -20, (-170, 0), (36, 4, -30, 24), -1.0, (30, -50), 20, 10),
    pose(-4, -14, (-166, -16), (14, 40, -8, 16), -0.6, (10, -50), 20, 10),
    pose(-8, -20, (-170, 0), (-30, 24, 36, 4), -1.0, (-20, -50), 20, 10),
    pose(-4, -14, (-166, -16), (-8, 30, 14, 30), -0.6, (0, -50), 20, 10),
]
# the juggler between the touches: knees give, push up, knee drawn, boot drawn, boot down, heel
# drawn, heel out, out farther, heel down, load overhead, load thrown up, lob drawn, lob thrown,
# the beat half way, ready, ready lower
SPRING = [
    pose(26, 26, (-20, -10), (36, 50, -62, 76), -3.8, (60, -40), 16),
    pose(20, -24, (-80, 0), (54, 10, -40, 30), -1.4, (70, -20), 50, 20),
    pose(-2, 18, (50, -40), (24, 20, -56, 88), -1.0, (30, -50), 16, 6),
    pose(-18, 14, (60, -30), (14, 22, -104, 84), -0.6, (60, -30), -6, -4),
    pose(-8, 8, (40, -30), (22, 30, -62, 30), -1.6, (40, -40), 24, 10),
    pose(24, 10, (-40, -40), (-46, 96, 4, 16), -1.2, (-20, -60), 20, 10),
    pose(56, -10, (-90, -10), (92, 0, -8, 18), -0.8, (-80, -20), 20, 6),
    pose(64, -10, (-96, -6), (108, 0, -2, 12), -0.4, (-90, -10), 14, 4),
    pose(26, 0, (-60, -30), (56, 50, -20, 26), -1.6, (-40, -40), 36, 16),
    pose(-2, -10, (-150, -30), (34, 56, -50, 74), -3.4, (50, -40), 10, 4),
    pose(-16, -26, (-174, 0), (26, 0, -18, 0), 1.4, (70, -10), 56, 34),
    pose(-32, 50, (170, -20), (0, 50, -40, 10), -1.8, (-100, -10), -30, -14),
    pose(42, -50, (-70, 0), (58, 0, -54, 34), -1.8, (100, -10), 84, 40),
    pose(14, 0, (-60, -40), (30, 36, -54, 34), -2.6, (0, -40), 30, 14),
    pose(10, 6, (-40, -60), (30, 34, -34, 46), -2.0, (30, -60), 16, 6),
    pose(12, 8, (-36, -64), (34, 42, -38, 56), -2.6, (34, -60), 14, 5),
]
# the launcher: reach, braced, thrown back, kneeling with the sleeve up, its kick, flung, settling
SHELL = [
    pose(44, -44, (-90, 0), (60, 0, -56, 38), -2.2, (80, -20), 70, 34),
    pose(8, 26, (-88, -4), (36, 20, -50, 40), -2.4, (-70, -70), 10),
    pose(-32, 10, (-94, 0), (14, 50, -56, 4), -2.4, (-60, -50), -60, -30),
    pose(-14, 20, (-146, 0), (10, 96, -76, 80), -5.6, (-100, -40), -10),
    pose(6, 26, (-138, -12), (24, 100, -84, 96), -7.0, (-80, -60), 30, 20),
    pose(-58, 0, (-84, 0), (-60, 40, -80, 20), 0, (-90, -20), -80, -40),
    pose(20, 0, (-70, -20), (40, 70, -50, 84), -4.4, (60, -30), 60, 30),
]
CARRY = [
    pose(16, -16, (-90, 0), (40, 4, -36, 30), -1.4, (40, -50), 40, 16),
    pose(12, -12, (-88, -4), (16, 44, -10, 30), -0.8, (20, -60), 30, 10),
    pose(16, -16, (-90, 0), (-34, 30, 40, 6), -1.4, (0, -60), 40, 16),
    pose(12, -12, (-88, -4), (-10, 40, 16, 40), -0.8, (20, -60), 30, 10),
]


def heel(step):
    """he is the club: out straight from the hand on the grass, a turn a frame"""
    out = pose(64, 0, (0, 0), (20, 0, 4, 0), 0.0, (-40, -30), 20)
    out["pivot"] = (64, -360 * step / 14, 0)
    return out


# the last two: the knees come in under him, then he crouches over the hand
RISE = [
    pose(62, 0, (0, 0), (40, 70, 6, 84), -1.0, (-40, -30), 20),
    pose(36, -8, (0, 0), (10, 100, -66, 104), -4.4, (-30, -60), 10),
]
HEEL = [heel(step) for step in range(14)] + RISE
POSES = {
    "hn_club": CLUB, "hn_drag": DRAG, "hn_sole": SOLE, "hn_stamp": STAMP, "hn_hurl": HURL,
    "hn_heel": HEEL, "hn_juggle": JUGGLE, "hn_under": UNDER, "hn_shell": SHELL, "hn_carry": CARRY,
    "hn_spring": SPRING,
}

made = B.shots(POSES, bare=POSES)
for facing in ("down", "up"):
    shot = next(s for s in made["SHOTS"] if s[0] == "bare_hn_sole")
    made["SHOTS"].append(("bare_hn_sole_" + facing, shot[1], facing) + shot[3:])
globals().update(made)
