# the cyborg's change page: poses for the change in and back (base.py says how), each also without
# the machine arm and the arm alone, so it can glow, open or fall by itself

import importlib.util
import os

# the exhausts come and go with the arm (rig.py)
os.environ["CYBORG_PIPES"] = "arm"
_here = os.path.dirname(os.path.abspath(__file__))


def _load(name):
    spec = importlib.util.spec_from_file_location(name, os.path.join(_here, name + ".py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


B = _load("base")
P = _load("pitch").P

# P(lean, turn, near arm (upper, out, fore), far arm, front leg, back leg, high, cape, bend):
# the near arm hangs at lean + upper + fore 0, -90 is ahead, -180 up
POSES = {
    # the fist drawn back, driven into the earth, strained at, torn out, held up hot, shaken off
    "ch_cast": [
        P(-16, 34, (60, 8, -70), (-70, -30), (-50, 60), (20, 20), -0.6, -14),
        P(46, -30, (-44, 0, -4), (60, -40), (-86, 92), (44, 50), -4.6, 58, 10),
        P(52, -34, (-48, 0, -6), (74, -40), (-88, 96), (46, 54), -5.0, 30, 12),
        P(42, -26, (-40, 0, -6), (50, -60), (-84, 92), (42, 50), -4.4, 16, 6),
        P(-8, 10, (-40, 0, -14), (-40, -40), (-50, 52), (30, 24), -1.6, -30),
        P(-22, 30, (-62, 0, -56), (40, -40), (-40, 26), (26, 14), -0.4, -40),
        P(-12, 30, (-70, 0, -50), (30, -40), (-36, 24), (24, 14), -0.6, 10),
        P(22, -30, (-70, 0, -6), (60, -30), (-48, 36), (36, 14), -1.6, 60),
        P(8, -14, (-24, 0, -20), (20, -30), (-20, 20), (18, 10), -0.6, 26),
    ],
    # the shoulder clutched, a jolt a plate, the arm flung out, the fist shut before his face
    "ch_turn": [
        P(18, -10, (-6, 0, -30), (-60, -96), (-34, 40), (18, 22), -1.2, 16),
        P(-14, 16, (-20, 10, -30), (-56, -96), (-30, 22), (22, 16), -0.6, -24),
        P(24, -18, (-40, 6, -20), (-64, -92), (-46, 50), (24, 26), -2.2, 40),
        P(-10, 14, (-60, 8, -20), (-50, -90), (-34, 26), (24, 18), -0.8, -20),
        P(18, -30, (-108, 0, -4), (40, -50), (-54, 40), (44, 10), -2.0, 50),
        P(-12, 8, (-64, 0, -96), (24, -40), (-30, 18), (24, 12), -0.4, -22),
        P(4, -8, (-30, 0, -40), (12, -26), (-16, 14), (14, 10), -0.4, 12),
    ],
    # he looks up, holds the arm to it, is driven to one knee, pushes up under it, swings it down
    "ch_call": [
        P(-18, 20, (-40, 0, -50), (20, -30), (-20, 12), (16, 10), 0, -10),
        P(-14, 34, (-78, 0, -74), (30, -40), (-40, 34), (30, 22), -1.0, -18),
        P(14, 34, (-108, 0, -72), (-50, -60), (-88, 96), (40, 60), -5.0, 60, 6),
        P(20, 34, (-106, 0, -86), (-60, -60), (-90, 100), (42, 64), -5.4, 34, 10),
        P(0, 34, (-94, 0, -72), (-30, -50), (-56, 56), (30, 34), -2.2, 0),
        P(26, -34, (-90, 0, -8), (64, -30), (-56, 40), (42, 10), -2.0, 64),
        P(8, -14, (-30, 0, -24), (20, -30), (-22, 20), (18, 10), -0.6, 28),
    ],
    # back: the arm held off and watched, let hang, the own hand shaken out
    "ch_melt": [
        P(-6, 14, (-56, 10, -20), (10, -30), (-24, 16), (18, 10), -0.4, -6),
        P(10, 4, (-26, 14, -10), (16, -40), (-28, 28), (20, 16), -1.0, 12),
        P(18, -10, (-34, 8, -30), (-30, -60), (-32, 36), (20, 22), -1.6, 20),
        P(4, -6, (-50, 0, -50), (10, -30), (-14, 14), (14, 8), -0.2, 8),
    ],
    # back: the arm thrown up, let go of with a kick down into the knees, looked after
    "ch_send": [
        P(12, 10, (-10, 0, -40), (-30, -40), (-60, 70), (30, 36), -3.0, 20, 6),
        P(-8, 34, (-86, 0, -74), (30, -40), (-36, 24), (28, 14), -0.2, -30),
        P(16, -6, (-120, 0, -30), (-40, -50), (-76, 84), (36, 50), -4.0, 56, 8),
        P(-16, 16, (-10, 0, -20), (10, -20), (-20, 12), (16, 10), 0, -12),
    ],
}
globals().update(B.shots(POSES, bare=tuple(POSES), arm=tuple(POSES)))
