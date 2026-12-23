# the cyborg's weapons page, the tuning fork: poses (base.py says how)

import importlib.util
import os

_spec = importlib.util.spec_from_file_location(
    "base", os.path.join(os.path.dirname(os.path.abspath(__file__)), "base.py"))
B = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(B)
K, D, I = B.K, B.D, B.I


# pivot, spine turn, near arm (upper, out, fore), far arm (upper, fore), front leg (thigh, shin),
# back leg (thigh, shin), root height, cape, bend. the fork lies along the near forearm: its angle
# is 90 + pivot + upper + fore, 0 ahead, -90 up
def P(lean, turn, near, far, front, back, high, cape=10, bend=0):
    return dict(pivot=(lean, 0, 0), spine=(bend, turn, 0),
                upperarm_R=(near[0], 0, near[1]), forearm_R=(near[2], 0, 0),
                upperarm_L=(far[0], 0, 0), forearm_L=(far[1], 0, 0),
                thigh_L=(front[0], 0, 0), shin_L=(front[1], 0, 0),
                thigh_R=(back[0], 0, 0), shin_R=(back[1], 0, 0),
                cape=(cape, 0, 0), cape_low=(max(0, cape - 20), 0, 0),
                root=("loc", 0, 0, high if high > 0 else high * 0.45))


STRIDE = [((-38, 14), (30, 14), -0.8), ((-14, 40), (6, 10), 0.2),
          ((30, 14), (-38, 14), -0.8), ((6, 10), (-14, 40), 0.2)]

POSES = {
    # down from over the shoulder, thrown back up by its own ring
    "fk_cut": [
        P(-20, 30, (-170, 0, -30), (-60, -40), (-80, 84), (14, 10), 0.6, -20),
        P(28, -34, (-88, 0, 0), (70, -30), (-60, 42), (52, 4), -2.4, 62),
        P(4, -20, (-120, 0, 0), (40, -50), (-46, 24), (38, 10), -1.0, 24),
    ],
    # back hand: the fork drawn in low along the grass before his knees, up through the front, high
    "fk_back": [
        P(30, 40, (24, 10, -122), (-110, -20), (-66, 78), (44, 46), -3.0, 26),
        P(-2, -40, (-128, 0, 0), (80, -20), (-48, 12), (40, 4), -0.2, 44),
        P(-20, -30, (-150, 0, -6), (60, -40), (-40, 6), (24, 14), 1.0, -28),
    ],
    # the stab: elbow drawn back, shot out, the prongs left in
    "fk_stab": [
        P(-18, 46, (70, 10, -128), (-100, -6), (-46, 34), (24, 44), -2.0, -20),
        P(40, -44, (-130, 0, 0), (84, -20), (-62, 44), (58, 2), -2.6, 74),
        P(24, -30, (-116, 0, 0), (56, -50), (-54, 34), (46, 6), -1.8, 34),
    ],
    # both hands high on his toes, down on one knee, thrown back off the ring
    "fk_break": [
        P(-30, 10, (-168, 0, -24), (-170, -24), (-72, 92), (12, 6), 2.8, -42),
        P(40, -34, (-126, 0, 0), (-96, -8), (-86, 92), (40, 52), -4.0, 46, 10),
        P(-22, -24, (-78, 0, 0), (70, -30), (-54, 10), (30, 34), -1.4, -34),
    ],
    # the tone held out before him as he walks
    "fk_hold": [P(12 + (i % 2) * 3, -24, (-104, 0, 0), (40 - i * 8, -60), f, b, h, 24 + i * 4)
                for i, (f, b, h) in enumerate(STRIDE)],
    # the kept tone carried on, the fork lifted before him, clear of the ground
    "fk_carry": [P(10 + (i % 2) * 3, -22, (-60, 0, -82 - (i % 2) * 6), (36 - i * 8, -56),
                   f, b, h, 26 + i * 4)
                 for i, (f, b, h) in enumerate(STRIDE)],
    # the fork drawn in under his arm, so that the flesh hand (tuned.zig draws it) gets to the string,
    # then pushed out like a bow while that hand draws the string to his chest
    "fk_reach": [
        P(16, -6, (-30, 0, -80), (-116, -4), (-54, 48), (38, 14), -2.4, 18),
        P(15, 10, (22, 10, -130), (-116, -4), (-58, 50), (40, 14), -2.6, 16),
        P(26, 24, (70, 10, -178), (-116, -4), (-70, 60), (48, 14), -3.2, 18),
        P(6, -24, (-80, 0, -24), (-116, -4), (-62, 40), (36, 24), -2.6, 8),
    ],
    # full draw, his weight on the back leg; let go; then fork and cape sink, twice
    "fk_pluck": [
        P(-10, -40, (-92, 0, 0), (-20, -120), (-60, 20), (16, 46), -2.4, -14),
        P(-24, 60, (-60, 0, -6), (-10, -130), (-50, 12), (14, 40), -1.2, -38),
        P(-10, 34, (-66, 0, -4), (-4, -70), (-46, 16), (20, 34), -1.6, 34),
        P(2, 10, (-64, 0, -4), (6, -40), (-40, 24), (24, 26), -1.8, 16),
        P(8, 0, (-54, 0, -4), (4, -24), (-38, 30), (26, 24), -2.2, 6),
        P(11, -6, (-55, 0, -4), (0, -30), (-42, 36), (28, 26), -2.8, 0),
    ],
    # the ground struck: high, driven in, knelt over it, wrenched out, flung open
    "fk_stamp": [
        P(-26, 14, (-184, 0, -8), (-176, -10), (-88, 92), (10, 6), 3.0, -44),
        P(46, -20, (-100, 0, 0), (-92, -8), (-88, 94), (42, 56), -4.0, 52, 6),
        P(18, -34, (-66, 0, 0), (74, -14), (-70, 74), (44, 46), -2.4, 20),
        P(-14, 24, (-42, 0, -10), (-44, -10), (-60, 34), (20, 40), -2.4, -14),
        P(-26, -10, (-112, 0, 0), (110, -10), (-46, 6), (28, 20), 0.6, -40),
    ],
    # the fork lifted before his face: he listens until it is silent, then lets it sink
    "fk_listen": [
        P(-4, -26, (-60, 0, -66), (-14, -30), (-44, 26), (28, 20), -1.4, 16),
        P(6, -20, (-56, 0, -58), (-8, -46), (-46, 34), (30, 24), -2.0, 8),
        P(10, -10, (-52, 0, -30), (0, -30), (-42, 34), (28, 26), -2.2, 2),
    ],
    # over the fork in the ground, stage by stage: both hands on it, his weight on it, dragged back
    # by it on spread legs. two of each, the tone shakes him between them
    "fk_press": [
        P(14, -20, (-70, 0, 0), (-66, -24), (-56, 44), (30, 24), -1.4, 14),
        P(17, -26, (-73, 0, 0), (-72, -20), (-56, 44), (30, 24), -1.6, 26),
        P(38, -34, (-94, 0, 0), (-96, -10), (-78, 66), (56, 6), -2.2, 44, 6),
        P(41, -28, (-97, 0, 0), (-90, -14), (-78, 66), (56, 6), -2.6, 58, 6),
        P(-20, -30, (-36, 0, 0), (100, -20), (-66, 16), (30, 40), -2.2, -20),
        P(-15, -40, (-41, 0, 0), (116, -10), (-66, 16), (30, 40), -1.8, 4),
    ],
    # he walks the fork on through the ground, his weight behind it
    "fk_plow": [P(26 + (i % 2) * 5, -24, (-94 - (i % 2) * 5, 0, 0), (-84 - i * 4, -16),
                  (f[0] * 1.2, f[1] + 20), (b[0] * 1.2, b[1] + 6), h - 2.0, 30 + i * 7, 4)
                for i, (f, b, h) in enumerate(STRIDE)],
}

globals().update(B.shots(POSES))
