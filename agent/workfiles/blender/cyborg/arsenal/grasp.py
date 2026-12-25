# the cyborg's thrower: the club, the rally, the tower, the claw: poses (base.py says how)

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
# the turn on one heel: the arm ahead with its catch, the other leg out behind
SOLE = [
    pose(34, -10, (-92, 0), (84, 0, -10, 24), -1.4, (-70, -30), 40, 20),
    pose(28, -10, (-86, 0), (88, 0, -4, 16), -0.8, (-60, -30), 46, 26),
]
HURL = [
    pose(44, -60, (-108, 0), (60, 0, -54, 30), -1.0, (100, -10), 90, 44),
    pose(30, -70, (-50, -10), (50, 0, -40, 34), -1.6, (80, -20), 50, 10),
]
# a load overhead, walking under it
UNDER = [
    pose(-8, -20, (-170, 0), (36, 4, -30, 24), -1.0, (30, -50), 20, 10),
    pose(-4, -14, (-166, -16), (14, 40, -8, 16), -0.6, (10, -50), 20, 10),
    pose(-8, -20, (-170, 0), (-30, 24, 36, 4), -1.0, (-20, -50), 20, 10),
    pose(-4, -14, (-166, -16), (-8, 30, 14, 30), -0.6, (0, -50), 20, 10),
]
# the tower: down for the foe, knees give under the load, leaning back, going ahead, the fell
TOWER = [
    pose(34, 26, (-40, -10), (34, 60, -60, 84), -4.4, (-60, -30), 20),
    pose(-4, -20, (-172, -10), (30, 60, -40, 70), -3.4, (-160, -20), 10, 4),
    pose(-26, -16, (-196, 0), (50, 14, -34, 6), -1.2, (-190, -10), -40, -20),
    pose(16, -20, (-160, 0), (56, 0, -44, 34), -1.6, (-150, -10), 50, 30),
    pose(56, -40, (-76, 0), (66, 0, -64, 60), -3.6, (-80, 0), 90, 50),
]
# behind the living shield: braced, drawn back, the long lunge, thrown back on his heels
GUARD = [
    pose(20, 20, (-88, -8), (40, 40, -50, 50), -3.0, (-70, -40), 16, 6),
    pose(-14, 44, (-70, -60), (10, 60, -50, 26), -2.6, (-80, -20), -20, -8),
    pose(52, -56, (-92, 0), (70, 0, -66, 48), -3.2, (100, -10), 90, 44),
    pose(-30, 14, (-90, 0), (4, 40, -58, 4), -2.2, (-80, -40), -60, -30),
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
# his tower came down on him: his knees give, off his feet; on his back, his legs after him; up
FLOORED = [
    pose(10, -10, (-176, -30), (40, 60, -66, 100), -4.6, (-160, -40), 10),
    pose(-48, 10, (-130, -20), (-30, 30, -64, 40), 0.6, (-110, -20), -40, -20),
]
LIES = [
    pose(-88, 0, (-30, -20), (4, 14, -14, 20), -3.0, (40, -20), 0, 0),
    pose(-80, 0, (-110, -20), (-50, 20, -74, 40), -2.4, (-130, -20), 0, 0),
]
SITS = [
    pose(-34, 0, (40, -10), (-60, 30, -84, 70), -4.0, (50, -10), -10, 0),
    pose(36, -8, (0, 0), (10, 100, -66, 104), -4.4, (-30, -60), 10),
]
HEEL = [heel(step) for step in range(14)] + RISE
POSES = {
    "hn_club": CLUB, "hn_drag": DRAG, "hn_sole": SOLE, "hn_hurl": HURL, "hn_heel": HEEL,
    "hn_under": UNDER, "hn_carry": CARRY, "hn_tower": TOWER, "hn_guard": GUARD,
    "hn_floored": FLOORED, "hn_lies": LIES, "hn_sits": SITS,
}

made = B.shots(POSES, bare=POSES)
for facing in ("down", "up"):
    shot = next(s for s in made["SHOTS"] if s[0] == "bare_hn_sole")
    made["SHOTS"].append(("bare_hn_sole_" + facing, shot[1], facing) + shot[3:])
globals().update(made)
