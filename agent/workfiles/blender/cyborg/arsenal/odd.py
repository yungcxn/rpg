# the arsenal's esoteric weapons: poses (base.py says how)

import importlib.util
import os

_spec = importlib.util.spec_from_file_location(
    "base", os.path.join(os.path.dirname(os.path.abspath(__file__)), "base.py"))
B = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(B)


# pivot, spine turn, near arm (upper, out, fore), far arm (upper, fore), front leg (thigh, shin),
# back leg (thigh, shin), root height, cape
def P(lean, turn, near, far, front, back, high, cape=10, bend=0):
    return dict(pivot=(lean, 0, 0), spine=(bend, turn, 0),
                upperarm_R=(near[0], 0, near[1]), forearm_R=(near[2], 0, 0),
                upperarm_L=(far[0], 0, 0), forearm_L=(far[1], 0, 0),
                thigh_L=(front[0], 0, 0), shin_L=(front[1], 0, 0),
                thigh_R=(back[0], 0, 0), shin_R=(back[1], 0, 0),
                cape=(cape, 0, 0), cape_low=(max(0, cape - 20), 0, 0), root=("loc", 0, 0, high))


POSES = {
    # the hand at the lens, the kick of the flash
    "od_look": [
        P(14, 20, (60, 20, -70), (-120, -70), (-34, 34), (30, 20), -1.8, 6),
        P(-22, -16, (50, 30, -20), (-110, -80), (-46, 6), (30, 30), -0.8, -30),
    ],
    # a short flick of the blade: coiled across, whipped out, held
    "od_snip": [
        P(-6, 40, (110, 10, -30), (-90, -10), (-40, 30), (30, 26), -1.8, -14),
        P(30, -44, (-124, 0, -2), (70, -30), (-56, 40), (52, 4), -2.0, 64),
        P(20, -34, (-70, 0, -10), (50, -50), (-46, 34), (44, 6), -1.6, 30),
    ],
    # the print taken, drawn in to the chest, crushed, thrown over the shoulder
    "od_crush": [
        P(30, -36, (-122, 0, -2), (60, -40), (-54, 34), (50, 6), -1.6, 46),
        P(-16, 34, (-20, 0, -110), (-40, -100), (-46, 20), (20, 36), -1.8, -26),
        P(34, 40, (-10, 0, -120), (-60, -100), (-60, 80), (40, 50), -4.4, 6, 14),
        P(-26, 10, (140, 0, -10), (40, -60), (-44, 10), (20, 24), -0.6, -34),
    ],
    # the needle thrown: drawn far back, shot out, the second from below
    "od_sew": [
        P(-16, 44, (110, 10, -20), (-100, -4), (-46, 26), (20, 44), -1.8, -20),
        P(38, -44, (-132, 0, 0), (80, -20), (-60, 44), (56, 2), -2.4, 74),
        P(26, 44, (90, 10, -10), (-90, -20), (-50, 60), (34, 40), -3.8, 10, 8),
        P(-6, -40, (-104, 0, 0), (70, -30), (-44, 16), (40, 2), -0.4, 50),
    ],
    # the thread wound round the fist, hauled off his heels, the last jerk down on one knee
    "od_haul": [
        P(34, -36, (-124, 0, 0), (-120, -10), (-60, 50), (44, 10), -2.6, 40),
        P(-24, 20, (-50, 0, -50), (-60, -40), (-54, 14), (4, 50), -2.4, -34),
        P(-38, 60, (70, 20, -20), (-20, -80), (-66, 14), (0, 74), -4.4, -50),
        P(-14, 40, (50, 10, -40), (-20, -70), (-44, 30), (14, 50), -2.8, 10),
    ],
    # the fork: raised, struck on the lifted knee, held out humming; raised high, struck low, up
    "od_tone": [
        P(-12, 10, (120, 0, -30), (-80, -20), (-70, 90), (10, 8), 0.2, -14),
        P(24, -10, (-50, 0, -10), (60, -60), (-106, 100), (14, 14), -0.8, 14, 8),
        P(16, -26, (-108, 0, 0), (50, -50), (-44, 26), (40, 6), -1.2, 30),
        P(-26, 24, (150, 0, -10), (-150, -20), (-90, 90), (10, 6), 2.4, -40),
        P(44, -20, (-60, 0, -6), (-50, -40), (-80, 90), (40, 44), -4.0, 40, 14),
        P(-14, -30, (-80, 0, 0), (-76, -6), (-50, 14), (30, 30), -1.6, -24),
    ],
    # the needle of the dial: arm up, turned with the hour left and right, folded in, at noon
    "od_dial": [
        P(-4, 0, (-172, 0, 0), (16, -20), (-20, 4), (20, 4), 0.2, 4),
        P(-14, 50, (-160, 10, -4), (60, -20), (-36, 16), (26, 20), -0.8, -26),
        P(16, -50, (-186, -10, -4), (-60, -20), (-40, 20), (36, 6), -0.8, 44),
        P(40, 10, (-60, 0, -100), (-40, -100), (-60, 90), (34, 70), -5.0, 6, 16),
        P(-16, -10, (-160, 0, 0), (-150, -10), (-16, 0), (16, 0), 2.6, -30),
    ],
    # the knife: drawn across, let go low, the look after it
    "od_nail": [
        P(-14, 60, (120, 20, -40), (-90, -10), (-44, 30), (24, 40), -1.8, -20),
        P(44, -50, (-104, 0, 0), (100, -10), (-64, 50), (60, 4), -3.0, 74),
        P(16, -24, (-40, 0, -10), (40, -40), (-40, 34), (36, 10), -1.6, 20),
    ],
    # at the shadow: the blade raised, struck in the ground, the grip, torn up, flung out behind
    "od_reap": [
        P(-20, 24, (150, 0, -20), (-110, -20), (-50, 20), (24, 24), 1.4, -26),
        P(52, -30, (-84, 0, 0), (90, -20), (-74, 60), (56, 10), -4.0, 50, 10),
        P(58, 0, (-50, 0, -10), (-70, -10), (-70, 80), (40, 50), -4.8, 10, 16),
        P(-32, 20, (-110, 0, -10), (-100, -20), (-54, 10), (10, 40), -1.0, -46),
        P(-20, 60, (110, 30, 0), (50, -30), (-50, 10), (20, 20), -0.8, -40),
    ],
    # the great stroke: dipped low behind, up through the front, high, drawn down, lifted off
    "od_brush": [
        P(36, 50, (80, 20, -10), (-90, -20), (-60, 70), (40, 50), -4.4, 10),
        P(26, -10, (-80, 0, -6), (60, -40), (-54, 40), (44, 10), -2.2, 40),
        P(-24, -30, (-130, 0, 0), (80, -30), (-46, 6), (30, 6), 0.8, -34),
        P(34, -50, (-118, 0, 0), (100, -10), (-60, 40), (56, 2), -2.0, 70),
        P(-8, -10, (100, 0, -20), (-40, -60), (-34, 14), (24, 18), -0.8, -16),
    ],
    # the seal: the fist cocked by the ear, driven up into the stroke, held
    "od_seal": [
        P(-10, 50, (90, 20, -100), (-110, -4), (-46, 50), (30, 40), -3.0, -20),
        P(22, -50, (-134, 0, 0), (90, -30), (-54, 20), (56, 0), 0.8, 74),
        P(12, -36, (-116, 0, 0), (60, -50), (-42, 16), (44, 4), -0.8, 30),
    ],
}

globals().update(B.shots(POSES))
