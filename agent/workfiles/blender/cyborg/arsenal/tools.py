# the arsenal's tools: machines the arm turns into (base.py says how)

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


LUNGE = dict(front=(-58, 52), back=(48, 6), z=-2.4, cape=54, low=20)
BRACED = dict(front=(-34, 40), back=(34, 24), z=-1.6)

POSES = {
    # shown, wound up, bowled, tugged, yanked over, heels dug in, dragged, caught
    "tl_wheel": [
        P(10, -48, -30, 6, off=(-50, -50), z=-0.8),
        P(4, 62, -8, 34, front=(-44, 50), back=(10, 10), off=(-50, -20), cape=-8),
        P(38, -66, -4, -36, off=(50, -20), **LUNGE),
        P(-12, -92, -20, 4, front=(-40, 14), back=(10, 40), off=(-70, -10), z=-1.4, cape=-14),
        P(-10, -196, -20, -30, front=(-22, 6), back=(26, 10), off=(40, -30), z=0.2, cape=-20),
        P(-24, -84, -4, 0, front=(-52, 20), back=(-22, 48), off=(-60, -4), z=-3.0, cape=-4),
        P(-32, -88, -2, 0, front=(-66, 14), back=(-40, 30), off=(-58, -2), z=-3.4, cape=44, low=30),
        P(18, -88, -30, 10, off=(-60, -30), cape=30, **{k: BRACED[k] for k in ("front", "back",
          "z")}),
    ],
    # opened to the sky, wound, the fencer's lunge, behind the shield, leaning into the saw,
    # crouched, hung twice, feet first down, kneeling
    "tl_umbrella": [
        P(-4, -128, -6, -14, front=(-14, 4), back=(16, 6), off=(24, -30), z=0, cape=-6),
        P(-4, -10, -84, 34, front=(-36, 40), back=(18, 30), off=(-60, -10), z=-1.4, cape=-8),
        P(36, -97, -2, -34, off=(64, -6), **LUNGE),
        P(16, -84, -14, 10, front=(-44, 56), back=(34, 34), off=(-50, -60), z=-2.4, cape=8),
        P(30, -95, -4, -16, front=(-48, 48), back=(44, 12), off=(-60, -40), z=-2.0, cape=40),
        P(26, -150, -10, 0, front=(-46, 80), back=(-18, 76), off=(30, -40), z=-3.4, cape=4),
        P(6, -178, -2, -6, front=(-16, 40), back=(22, 34), off=(24, -20), z=0, cape=-30, low=-20),
        P(-6, -184, -2, 6, front=(-34, 30), back=(4, 50), off=(34, -30), z=0, cape=-20, low=-30),
        P(16, -12, -4, 0, front=(-60, 96), back=(-30, 90), off=(-140, -20), z=0.6, cape=-70,
          low=-30),
        P(30, -22, -10, -10, front=(-66, 88), back=(30, 80), off=(60, -20), z=-4.0, cape=-20),
    ],
    # looked at, wound, driven in, low behind, torn up, leaping, head down, out of the earth, knee
    "tl_drill": [
        P(2, -44, -84, 10, front=(-18, 8), back=(20, 8), off=(-40, -70), z=-0.2, cape=0),
        P(14, 58, -96, 38, front=(-34, 44), back=(24, 20), off=(-60, -20), z=-1.8, cape=-4),
        P(42, -98, -2, -40, off=(50, -30), **LUNGE),
        P(40, 44, -10, 34, front=(-54, 72), back=(20, 50), off=(-30, -50), z=-3.2, cape=10),
        P(-10, -166, -4, -30, front=(-10, 4), back=(20, 4), off=(50, -10), z=0.8, cape=-26),
        P(20, -172, -6, 0, front=(-70, 90), back=(-20, 80), off=(40, -40), z=1.6, cape=-30),
        P(150, -6, -2, 0, front=(150, 20), back=(172, 14), off=(-120, -10), z=1.4, cape=30),
        P(-2, -178, -2, -8, front=(6, 14), back=(20, 24), off=(16, -8), z=1.0, cape=-10),
        P(32, -26, -20, -14, front=(-66, 88), back=(28, 84), off=(60, -30), z=-4.0, cape=-24),
    ],
    # prongs out, wound, slapped on, arms crossed low, over them, fists down, landed, let go
    "tl_poles": [
        P(8, -66, -10, 0, front=(-28, 24), back=(28, 16), off=(-40, -60), z=-1.0),
        P(6, 66, -40, 40, front=(-40, 44), back=(14, 20), off=(-60, -20), z=-1.4, cape=-8),
        P(32, -100, -2, -36, off=(56, -20), **LUNGE),
        P(30, -40, -100, 10, front=(-44, 80), back=(-10, 74), off=(-60, -100), z=-3.4, cape=6),
        P(12, -190, -10, 0, front=(-78, 100), back=(-44, 96), off=(-150, -20), z=2.0, cape=-40),
        P(56, -10, -4, 0, front=(-40, 100), back=(10, 100), off=(-60, -6), z=1.0, cape=-60,
          low=-20),
        P(44, -14, -6, 0, front=(-50, 90), back=(-10, 90), off=(-50, -10), z=-3.0, cape=-10),
        P(-10, -120, -10, -20, front=(-34, 10), back=(30, 10), off=(-90, -20), z=0.4, cape=-30),
    ],
    # loaded with the other hand, set on the foot, kicked back, the hammer up, down, held
    "tl_nailer": [
        P(8, -62, -46, 12, front=(-24, 18), back=(24, 12), off=(-66, -40), z=-0.8),
        P(48, -38, -4, -24, front=(-60, 66), back=(46, 14), off=(40, -50), z=-3.0, cape=30),
        P(30, -64, -30, -4, front=(-48, 48), back=(40, 14), off=(50, -50), z=-2.2, cape=8),
        P(-16, -206, -24, -30, front=(-34, 10), back=(26, 4), off=(-80, -20), z=0.8, cape=-26),
        P(58, -28, -2, -20, front=(-70, 84), back=(36, 60), off=(70, -20), z=-4.2, cape=-50,
          low=-20),
        P(46, -26, -14, -14, front=(-68, 88), back=(32, 72), off=(50, -40), z=-4.0, cape=10),
    ],
    # the pipe drawn, wound, lashed, held over the shoulder, stabbed, breath in, blown twice, tap
    "tl_glass": [
        P(4, -78, -16, -4, front=(-20, 10), back=(20, 8), off=(-70, -30), z=-0.4),
        P(2, 70, -20, 40, front=(-40, 46), back=(12, 16), off=(-50, -20), z=-1.2, cape=-8),
        P(32, -96, -2, -34, off=(56, -10), **LUNGE),
        P(4, -214, -40, 24, front=(-30, 30), back=(22, 14), off=(-70, -20), z=-0.8, cape=-10),
        P(42, -92, -2, -40, off=(66, -4), **LUNGE),
        P(-24, -70, -56, 16, front=(-26, 8), back=(24, 6), off=(60, -30), z=0.4, cape=-24),
        P(20, -102, -14, -6, front=(-34, 34), back=(34, 14), off=(50, -70), z=-1.2, cape=20),
        P(34, -100, -8, -10, front=(-48, 52), back=(42, 16), off=(64, -70), z=-2.2, cape=40),
        P(-2, -94, -4, -26, front=(-12, 2), back=(16, 4), off=(20, -90), z=0, cape=0),
    ],
}

globals().update(B.shots(POSES))
