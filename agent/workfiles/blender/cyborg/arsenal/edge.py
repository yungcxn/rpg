# the cyborg's weapons page, the saber's light: hits while the blade passes: poses (base.py says how)

import importlib.util
import os

_spec = importlib.util.spec_from_file_location(
    "base", os.path.join(os.path.dirname(os.path.abspath(__file__)), "base.py"))
B = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(B)
K, D, I = B.K, B.D, B.I

# a stance with the legs given against the ground, not the leaning body: front and back foot in
# degrees off straight down, the knees after them
def legs(lean, front, knee, back, heel, lead="L", **rest):
    rear = "R" if lead == "L" else "L"
    return dict({"pivot": (lean, 0, 0), "thigh_" + lead: (-lean - front, 0, 0),
                 "shin_" + lead: (knee, 0, 0), "thigh_" + rear: (back - lean, 0, 0),
                 "shin_" + rear: (heel, 0, 0)}, **rest)


def arms(near, elbow, far, far_elbow, wide=0):
    return dict(upperarm_R=(near, 0, wide), forearm_R=(elbow, 0, 0),
                upperarm_L=(far, 0, -10), forearm_L=(far_elbow, 0, 0))


def low(z):
    return ("loc", 0, 0, z)


# the chop: coiled over the back foot, the bite, two presses down, through, up
CHOP = [
    dict(legs(-6, 24, 20, 18, 20), **arms(-164, -34, -120, -50), spine=(-10, 18, 0),
         cape=(-14, 0, 0), root=low(-0.6)),
    dict(legs(-16, 46, 44, 14, 6), **arms(-190, -50, -150, -50), spine=(-16, 28, 0),
         cape=(-24, 0, 0), cape_low=(-10, 0, 0), root=low(0.2)),
    dict(legs(18, 44, 6, 34, 16), **arms(-122, -8, -108, -20), spine=(6, -20, 0),
         cape=(54, 0, 0), cape_low=(26, 0, 0), root=low(-0.9)),
    dict(legs(26, 50, 16, 42, 10), **arms(-120, -6, -104, -16), spine=(12, -24, 0),
         cape=(40, 0, 0), cape_low=(20, 0, 0), root=low(-1.3)),
    dict(legs(34, 54, 28, 50, 4), **arms(-122, -6, -104, -14), spine=(16, -26, 0),
         cape=(28, 0, 0), cape_low=(14, 0, 0), root=low(-1.8)),
    dict(legs(46, 62, 34, 62, 0), **arms(-124, -4, 70, -20), spine=(20, -38, 0),
         cape=(74, 0, 0), cape_low=(38, 0, 0), root=low(-2.2)),
    dict(legs(18, 30, 20, 26, 10), **arms(-50, -30, 30, -40), spine=(6, -12, 0),
         cape=(26, 0, 0), root=low(-0.8)),
]

# the way back: the blade drawn low behind him, then up through the foe from under it
BACK = [
    dict(legs(4, 30, 34, 24, 16, "R"), **arms(78, -4, -60, -60, 10), spine=(0, 28, 0),
         cape=(4, 0, 0), root=low(-1.2)),
    dict(legs(10, 48, 60, 34, 16, "R"), **arms(108, -2, -80, -70, 12), spine=(2, 36, 0),
         cape=(-8, 0, 0), root=low(-2.0)),
    dict(legs(28, 54, 36, 44, 12, "R"), **arms(-88, -4, 60, -40), spine=(4, -18, 0),
         cape=(54, 0, 0), cape_low=(26, 0, 0), root=low(-1.8)),
    dict(legs(16, 48, 22, 40, 14, "R"), **arms(-90, -4, 66, -34), spine=(0, -28, 0),
         cape=(42, 0, 0), cape_low=(18, 0, 0), root=low(-1.2)),
    dict(legs(4, 38, 10, 36, 12, "R"), **arms(-108, -4, 70, -30), spine=(-8, -34, 0),
         cape=(28, 0, 0), cape_low=(10, 0, 0), root=low(-0.6)),
    dict(legs(-18, 26, 0, 40, 8, "R"), **arms(-140, -4, 90, -10), spine=(-16, -44, 0),
         cape=(-30, 0, 0), cape_low=(-16, 0, 0), root=low(0.4)),
    dict(legs(0, 20, 8, 20, 10, "R"), **arms(-130, -30, 40, -40), spine=(-4, -20, 0),
         cape=(16, 0, 0), root=low(-0.2)),
]

# the lance: wound up behind the hip, shot out, jammed in the body (his back leg shoves), out
LANCE = [
    dict(legs(4, 30, 36, 26, 16), **arms(70, -80, -60, -30, 8), spine=(0, 26, 0),
         cape=(4, 0, 0), root=low(-1.0)),
    dict(legs(12, 50, 62, 40, 12), **arms(104, -90, -84, -12, 8), spine=(0, 36, 0),
         cape=(-12, 0, 0), root=low(-2.0)),
    dict(legs(50, 64, 20, 70, 0), **arms(-112, -4, 70, -10), spine=(10, -36, 0),
         cape=(80, 0, 0), cape_low=(42, 0, 0), root=low(-0.8)),
    dict(legs(30, 60, 66, 52, 6), **arms(-92, -40, -60, -60), spine=(12, -8, 0),
         cape=(44, 0, 0), cape_low=(40, 0, 0), root=low(-1.6)),
    dict(legs(42, 66, 74, 62, 0), **arms(-108, -30, -80, -40), spine=(14, -16, 0),
         cape=(28, 0, 0), cape_low=(24, 0, 0), root=low(-2.2)),
    dict(legs(58, 74, 6, 80, 0), **arms(-106, -2, 90, -4), spine=(6, -46, 0),
         cape=(90, 0, 0), cape_low=(46, 0, 0), root=low(0.0)),
    dict(legs(-10, 60, 0, 4, 60), **arms(-80, -10, 76, -20), spine=(4, -30, 0),
         cape=(-34, 0, 0), cape_low=(-18, 0, 0), root=low(-1.8)),
    dict(legs(10, 34, 14, 18, 24), **arms(-50, -30, 40, -40), spine=(4, -12, 0),
         cape=(20, 0, 0), root=low(-0.9)),
]

# the held light: both hands on the hilt, he leans in and is shaken back
SAW = [
    dict(CHOP[3]),
    dict(legs(40, 58, 40, 58, 0), **arms(-98, -8, -84, -18), spine=(16, -24, 0),
         cape=(14, 0, 0), root=low(-2.0)),
    dict(legs(8, 42, 6, 36, 20), **arms(-104, -10, -92, -20), spine=(2, -14, 0),
         cape=(-14, 0, 0), root=low(-0.8)),
]

POSES = {"sb_chop": CHOP, "sb_back": BACK, "sb_lance": LANCE, "sb_saw": SAW}

globals().update(B.shots(POSES))
