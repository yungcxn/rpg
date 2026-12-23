# the cyborg's weapons page, the umbrella's sets: poses (base.py says how)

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

POSES = {
    # 0 shown, 1 wound, 2 the lunge, 3 the lunge on the other foot, 4 drawn back, 5 behind the
    # shield, 6 7 walking behind it, 8 into the saw, 9 crouched, 10 11 hung, 12 feet first down,
    # 13 kneeling, 14 getting up, 15 the shove, 16 tucked round the shaft as it turns over,
    # 17 thrown back on his heels behind the cloth, 18 19 the feet passing behind it, 20 kneeling
    # over the cane, 21 pulling it out of the ground
    "um_cane": [
        P(-4, -128, -6, -14, front=(-14, 4), back=(16, 6), off=(24, -30), z=0, cape=-6),
        P(-4, -10, -84, 34, front=(-36, 40), back=(18, 30), off=(-60, -10), z=-1.4, cape=-8),
        P(36, -97, -2, -34, off=(64, -6), **LUNGE),
        P(26, -106, -2, 26, front=(46, 10), back=(-60, 56), off=(-20, -70), z=-2.0, cape=34),
        P(6, -36, -96, 26, front=(-10, 34), back=(-26, 40), off=(-40, -30), z=-1.2, cape=20),
        P(16, -84, -14, 10, front=(-44, 56), back=(34, 34), off=(-50, -60), z=-2.4, cape=8),
        P(20, -88, -10, 8, front=(-42, 24), back=(34, 26), off=(-50, -50), z=-1.8, cape=14),
        P(18, -88, -12, 4, front=(18, 40), back=(-22, 34), off=(-46, -56), z=-1.2, cape=10),
        P(30, -95, -4, -16, front=(-48, 48), back=(44, 12), off=(-60, -40), z=-2.0, cape=40),
        P(26, -150, -10, 0, front=(-46, 80), back=(-18, 76), off=(30, -40), z=-3.4, cape=4),
        P(6, -178, -2, -6, front=(-16, 40), back=(22, 34), off=(24, -20), z=0, cape=-30, low=-20),
        P(-6, -184, -2, 6, front=(-34, 30), back=(4, 50), off=(34, -30), z=0, cape=-20, low=-30),
        P(16, -12, -4, 0, front=(-60, 96), back=(-30, 90), off=(-140, -20), z=0.6, cape=-70,
          low=-30),
        P(30, -22, -10, -10, front=(-66, 88), back=(30, 80), off=(60, -20), z=-4.0, cape=-20),
        P(12, -70, -40, 6, front=(-30, 40), back=(20, 30), off=(30, -40), z=-1.6, cape=6),
        P(44, -92, -2, -40, off=(80, -4), front=(-66, 54), back=(54, 4), z=-3.0, cape=70,
          low=30),
        P(14, -96, -16, 8, front=(-84, 118), back=(-52, 108), off=(-110, -40), z=0.8, cape=-44,
          low=-24),
        P(-14, -76, -34, 22, front=(-62, 14), back=(18, 62), off=(-96, -20), z=-2.8, cape=-34,
          low=-14),
        P(20, -88, -10, 8, front=(-8, 34), back=(4, 58), off=(-48, -54), z=-0.6, cape=16),
        P(18, -88, -12, 4, front=(4, 60), back=(-6, 26), off=(-48, -54), z=-0.6, cape=12),
        P(26, -78, -14, -10, front=(-66, 88), back=(30, 80), off=(40, -60), z=-4.0, cape=-30),
        P(-6, -98, -40, 14, front=(-40, 30), back=(22, 44), off=(-70, -70), z=-1.8, cape=-10),
    ],
    # 0 1 running, the cane trailing, 2 pulled off his feet, 3 gliding, 4 knees up under the
    # cloth, 5 the stab down, 6 thrown up, 7 the skid, 8 heels in, the cloth full, 9 turned on
    # them, 10 low under it
    "um_wind": [
        P(28, 50, -14, 16, front=(-52, 60), back=(44, 40), off=(-50, -70), z=-0.8, cape=50),
        P(28, 58, -14, -16, front=(40, 50), back=(-50, 56), off=(50, -70), z=-0.4, cape=58),
        P(-16, -160, -2, -10, front=(20, 20), back=(44, 34), off=(60, -20), z=0.8, cape=-30),
        P(34, -172, -2, -6, front=(44, 14), back=(66, 26), off=(70, -10), z=0, cape=56, low=30),
        P(8, -178, -4, 6, front=(-50, 70), back=(-10, 74), off=(40, -40), z=0, cape=-24),
        P(38, -14, -2, 0, front=(24, 76), back=(54, 80), off=(-160, -10), z=0.4, cape=-70,
          low=-30),
        P(-16, -20, -10, 14, front=(-76, 96), back=(-44, 90), off=(-120, -20), z=0.8, cape=-60),
        P(-14, -128, -20, 0, front=(-56, 18), back=(-6, 56), off=(70, -20), z=-2.6, cape=-20),
        P(-26, -196, -6, 26, front=(-58, 22), back=(6, 50), off=(-90, -50), z=-2.4, cape=-34),
        P(42, -94, -2, -38, off=(76, -4), **LUNGE),
        P(20, -172, -8, 0, front=(-64, 84), back=(36, 60), off=(-60, -20), z=-3.4, cape=16),
        P(16, -96, -16, 6, front=(-84, 118), back=(-52, 108), off=(-110, -40), z=0.8, cape=-44,
          low=-24),
        P(-34, 20, -30, 30, front=(-66, 20), back=(-20, 70), off=(70, -30), z=-1.6, cape=-50,
          low=-20),
        P(42, -26, -14, -16, front=(-58, 74), back=(40, 36), off=(-28, -16), z=-3.2, cape=24),
        P(16, -104, -8, 14, front=(-46, 22), back=(36, 28), off=(40, -60), z=-1.4, cape=24),
        P(14, -108, -8, -14, front=(28, 34), back=(-34, 30), off=(-50, -60), z=-1.2, cape=20),
    ],
    # 0 1 blown up by the blow on the cloth, 2 blown back by a big one, 3 on his heels in the earth
    # before it, the cane in its foot, 4 5 6 feet planted, turning under the cloth he whirls,
    # 7 8 hung, sowing, 9 twisting the cane in the earth, 10 tearing it out, 11 over the foe
    "um_mix": [
        P(-24, -150, -8, 24, front=(-64, 34), back=(30, 60), off=(86, -20), z=0.8, cape=-50, low=-30),
        P(-8, -176, -4, 8, front=(-46, 78), back=(28, 82), off=(70, -50), z=0.6, cape=-34, low=-30),
        P(-40, -120, -10, 30, front=(-84, 20), back=(-30, 40), off=(96, -10), z=0.8, cape=-66,
          low=-40),
        P(46, -50, -6, -24, front=(-74, 66), back=(56, 10), off=(-90, -30), z=-3.6, cape=60, low=20),
        P(-6, -180, -6, 40, front=(-44, 24), back=(38, 18), off=(-80, -10), z=-1.6, cape=30),
        P(4, -176, -6, -60, front=(-30, 40), back=(44, 20), off=(80, -10), z=-1.8, cape=-30),
        P(-4, -184, -6, 0, front=(-54, 34), back=(30, 30), off=(94, -6), z=-1.8, cape=44, low=30),
        P(18, -174, -4, -24, front=(-26, 40), back=(56, 44), off=(-88, -8), z=0, cape=44, low=20),
        P(26, -170, -4, 18, front=(10, 50), back=(30, 70), off=(-40, -90), z=0, cape=30, low=34),
        P(40, -64, -20, 44, front=(-72, 84), back=(44, 70), off=(-100, -40), z=-4.4, cape=20),
        P(-20, -124, -20, -20, front=(-52, 20), back=(16, 54), off=(80, -20), z=-1.8, cape=-34,
          low=-20),
        P(74, -120, -10, 10, front=(30, 90), back=(70, 60), off=(-150, -10), z=1.0, cape=-20, low=30),
    ],
}

globals().update(B.shots(POSES))
