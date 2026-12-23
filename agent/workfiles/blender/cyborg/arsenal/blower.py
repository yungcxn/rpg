# the cyborg's weapons page, the glass pipe's sets: poses (base.py says how)

import importlib.util
import os

_spec = importlib.util.spec_from_file_location(
    "base", os.path.join(os.path.dirname(os.path.abspath(__file__)), "base.py"))
B = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(B)
D = B.D


# aim is the machine arm's angle in the world: 0 hangs, -95 is level ahead, -180 straight up; the
# legs do not lean with the pivot, a negative thigh is ahead
def P(lean, aim, bend=-4, turn=-10, front=(-30, 30), back=(26, 16), off=(40, -40), z=-0.8,
      cape=10, low=0, tip=0):
    return D(pivot=(lean, 0, 0), spine=(0, turn, 0), thigh_L=(front[0], 0, 0),
             shin_L=(front[1], 0, 0), thigh_R=(back[0], 0, 0), shin_R=(back[1], 0, 0),
             upperarm_R=(aim - lean, 0, 0), forearm_R=(bend, 0, 0), upperarm_L=(off[0], 0, -8),
             forearm_L=(off[1], 0, 0), cape=(cape, 0, 0), cape_low=(low, 0, 0),
             root=("loc", tip, 0, z))


LUNGE = dict(front=(-58, 52), back=(48, 6), z=-1.6, cape=54, low=20)
POSES = {
    # shown, wound low, bowled, wound over the shoulder, thrown up backhand, coiled, stabbed,
    # ribbon high, ribbon low ahead, ribbon high on the other foot,
    # whirled round before him: up, far ahead, down, drawn in on the other foot
    "gl_lash": [
        P(4, -78, -16, -4, front=(-20, 10), back=(20, 8), off=(-70, -30), z=-0.4),
        P(2, 70, -20, 40, front=(-40, 46), back=(12, 16), off=(-50, -20), z=-1.2, cape=-8),
        P(32, -96, -2, -34, off=(56, -10), **LUNGE),
        P(-14, -206, -14, 26, front=(-46, 26), back=(20, 26), off=(-66, -20), z=-0.8, cape=-18),
        P(12, -136, -4, -44, front=(-40, 14), back=(40, 10), off=(70, -20), z=-0.4, cape=36),
        P(6, -236, -46, 34, front=(-36, 44), back=(24, 24), off=(-84, -6), z=-1.8, cape=-12),
        P(42, -92, -2, -40, off=(66, -4), **LUNGE),
        P(-8, -168, -10, -20, front=(-34, 20), back=(22, 20), off=(56, -40), z=-0.2, cape=-24),
        P(16, -112, -8, 10, front=(-44, 52), back=(30, 20), off=(-40, -40), z=-1.8, cape=20),
        P(-2, -190, -14, 20, front=(16, 30), back=(-34, 24), off=(-30, -60), z=0, cape=-10),
        P(-10, -132, -8, -6, front=(-34, 14), back=(26, 16), off=(50, -50), z=-0.2, cape=-18),
        P(20, -98, -4, -28, front=(-52, 40), back=(38, 10), off=(66, -20), z=-1.2, cape=30),
        P(14, -58, -10, 0, front=(-34, 48), back=(22, 26), off=(-40, -50), z=-1.7, cape=6),
        P(-12, -70, -40, 24, front=(10, 24), back=(-32, 26), off=(-60, -60), z=-0.2, cape=-22),
    ],
    # breath, blown, blown hard, breath deeper, dug in and bent back, let go, tapped, watched,
    # tapped out of a step
    "gl_blow": [
        P(-24, -70, -56, 16, front=(-26, 8), back=(24, 6), off=(60, -30), z=0.4, cape=-24),
        P(20, -102, -14, -6, front=(-34, 34), back=(34, 14), off=(50, -70), z=-1.2, cape=20),
        P(34, -100, -8, -10, front=(-48, 52), back=(42, 16), off=(64, -70), z=-1.2, cape=40),
        P(-34, -80, -50, 26, front=(-44, 10), back=(18, 34), off=(80, -20), z=-0.6, cape=-34),
        P(44, -98, -4, -22, front=(-60, 70), back=(52, 14), off=(84, -40), z=-1.4, cape=60, low=20),
        P(4, -78, -16, -4, front=(-20, 10), back=(20, 8), off=(-70, -30), z=-0.4),
        P(-2, -94, -4, -26, front=(-12, 2), back=(16, 4), off=(20, -90), z=0, cape=0),
        P(-10, 30, -20, 20, front=(-24, 6), back=(18, 14), off=(-30, -90), z=0, cape=-14),
        P(14, -96, -2, -32, front=(-46, 30), back=(38, 8), off=(44, -60), z=-1.0, cape=30),
    ],
    # mouth up, puffed, batter's coil, struck, followed round, rising bat coil, struck upward,
    # drawn back over the head, struck down from there, pipe low behind on a step, pipe upright
    "gl_bat": [
        P(-16, -88, -44, 10, front=(-28, 10), back=(22, 8), off=(-60, -60), z=0.2, cape=-20),
        P(16, -108, -10, -8, front=(-36, 30), back=(30, 14), off=(40, -80), z=-0.8, cape=16),
        P(-8, 104, -30, 56, front=(-30, 40), back=(16, 30), off=(60, -20), z=-1.2, cape=-20),
        P(24, -92, -2, -30, front=(-54, 40), back=(46, 8), off=(-70, -10), z=-1.8, cape=50, low=10),
        P(10, -120, -30, -70, front=(-40, 24), back=(44, 20), off=(-90, -30), z=-0.8, cape=70),
        P(20, 40, -10, 50, front=(-50, 70), back=(20, 40), off=(-40, -60), z=-1.2, cape=-6),
        P(-6, -150, -4, -36, front=(-30, 6), back=(34, 4), off=(80, -10), z=0.6, cape=40),
        P(-22, -212, -30, 22, front=(-62, 44), back=(14, 22), off=(-96, -10), z=-0.2, cape=-30),
        P(40, -74, -4, -34, front=(-64, 60), back=(56, 4), off=(76, -8), z=-2, cape=58, low=20),
        P(12, 20, -12, 40, front=(10, 30), back=(-30, 56), off=(-60, -30), z=-1.2, cape=16),
        P(-4, -180, -20, -6, front=(14, 24), back=(-28, 40), off=(20, -60), z=0.2, cape=-8),
    ],
    # walking with the glass on the pipe, a step and its passing on each foot; sprung back, skid
    "gl_far": [
        P(16, -102, -12, -8, front=(-38, 14), back=(32, 14), off=(46, -76), z=-1.0, cape=18),
        P(12, -103, -12, -4, front=(-6, 12), back=(-4, 62), off=(40, -70), z=0, cape=10),
        P(16, -102, -12, -12, front=(32, 14), back=(-38, 14), off=(52, -76), z=-1.0, cape=22),
        P(12, -103, -12, -6, front=(-4, 62), back=(-6, 12), off=(42, -70), z=0, cape=12),
        P(28, -60, -30, 10, front=(-70, 60), back=(30, 70), off=(60, -50), z=0.4, cape=-50),
        P(-20, 20, -20, 20, front=(-66, 30), back=(-10, 60), off=(-80, -10), z=-1.0, cape=-30),
    ],
    # the pipe on his shoulder: a step and its passing on each foot, flinched back behind his arm,
    # easy on one leg, the pipe on its way up
    "gl_easy": [
        P(6, -36, -118, -6, front=(-34, 12), back=(30, 14), off=(34, -30), z=-0.8, cape=16),
        P(2, -34, -120, 0, front=(-4, 10), back=(-2, 56), off=(6, -30), z=0.2, cape=6),
        P(6, -36, -118, -12, front=(30, 14), back=(-34, 12), off=(-34, -30), z=-0.8, cape=20),
        P(2, -34, -120, -4, front=(-2, 56), back=(-4, 10), off=(4, -30), z=0.2, cape=8),
        P(-26, -30, -120, 26, front=(-52, 24), back=(6, 40), off=(-104, -70), z=-1.4, cape=-34),
        P(-6, -34, -118, 4, front=(-16, 4), back=(14, 8), off=(20, -90), z=0, cape=-8),
        P(4, -110, -50, -10, front=(-24, 16), back=(22, 10), off=(30, -50), z=-0.4, cape=24),
    ],
}

globals().update(B.shots(POSES))
