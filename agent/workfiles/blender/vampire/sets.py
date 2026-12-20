# the vampire weapon sets' moves (vampire-weapon-ideas round 2, page mockups): kits.py's rig and
# poses, a shot per move facing right, each frame a pose 6 ticks apart; px kitframes
# vampire_sets renders them, px page draws the effects (agent/tool/px/form/vampire_sets/)

import importlib.util
import os

_here = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("kits_vampire", os.path.join(_here, "kits.py"))
K = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(K)
V = K.V

CELL, GROUND, TILT, BONES, PARTS = K.CELL, K.GROUND, K.TILT, K.BONES, K.PARTS
MARKS = {"face": "face", "hand": "hand.R", "hand_l": "hand.L", "neck": "neck"}
ACTIONS = dict(K.ACTIONS)
SHOTS = []
D = K.D

CLOSED = V.HIDDEN + V.WINGS
ARMS = V.WINGS
OPEN = []


def move(name, base, frames, facing="right"):
    poses = [p for p, _ in frames]
    hidden = [h for _, h in frames]
    ACTIONS[name] = [(base + 6 * i, V.pose(**p)) for i, p in enumerate(poses)]
    SHOTS.append((f"set_{name}", name, facing, [base + 6 * i for i in range(len(poses))], hidden))


def lean(**kw):
    return D(**kw)


STAND = K.STAND
READY = lean(root=("loc", 0, 0, -0.3), pivot=(6, 0, 0), upperarm_R=(-30, 0, 8),
             forearm_R=(-50, 0, 0), upperarm_L=(-20, 0, -8), forearm_L=(-40, 0, 0),
             cape=(-4, 0, 0))

# talons: three rakes, right, left, then both down
R1_WIND = lean(root=("loc", 0, 0, 0.2), pivot=(-4, 0, 0), spine=(-6, 0, 0),
               upperarm_R=(-125, 0, 10), forearm_R=(-50, 0, 0), upperarm_L=(10, 0, -12),
               forearm_L=(-30, 0, 0), cape=(4, 0, 0))
R1_CUT = lean(root=("loc", 0, 0, -0.8), pivot=(24, 0, 0), neck=(-10, 0, 0),
              upperarm_R=(-70, 0, 0), forearm_R=(-6, 0, 0), upperarm_L=(30, 0, -14),
              forearm_L=(-30, 0, 0), thigh_L=(-34, 0, 0), shin_L=(22, 0, 0),
              thigh_R=(18, 0, 0), shin_R=(10, 0, 0), cape=(-24, 0, 0), cape_low=(-12, 0, 0))
R1_FOLLOW = dict(R1_CUT, upperarm_R=(12, 0, 4), forearm_R=(-34, 0, 0), pivot=(28, 0, 0),
                 cape=(-30, 0, 0), cape_low=(-18, 0, 0))
R2_WIND = lean(root=("loc", 0, 0, -0.4), pivot=(10, 0, 0), spine=(-4, 0, 0),
               upperarm_L=(-125, 0, -10), forearm_L=(-50, 0, 0), upperarm_R=(20, 0, 10),
               forearm_R=(-40, 0, 0), thigh_L=(-20, 0, 0), shin_L=(14, 0, 0),
               cape=(-10, 0, 0))
R2_CUT = lean(root=("loc", 0, 0, -0.9), pivot=(26, 0, 0), neck=(-10, 0, 0),
              upperarm_L=(-70, 0, 0), forearm_L=(-6, 0, 0), upperarm_R=(30, 0, 14),
              forearm_R=(-30, 0, 0), thigh_L=(-36, 0, 0), shin_L=(24, 0, 0),
              thigh_R=(20, 0, 0), shin_R=(10, 0, 0), cape=(-26, 0, 0), cape_low=(-14, 0, 0))
R2_FOLLOW = dict(R2_CUT, upperarm_L=(14, 0, -4), forearm_L=(-34, 0, 0), pivot=(30, 0, 0),
                 cape=(-32, 0, 0))
R3_WIND = lean(root=("loc", 0, 0, 0.8), pivot=(-8, 0, 0), spine=(-10, 0, 0), neck=(6, 0, 0),
               upperarm_L=(-130, 0, -16), forearm_L=(-40, 0, 0), upperarm_R=(-130, 0, 16),
               forearm_R=(-40, 0, 0), thigh_L=(-14, 0, 0), shin_L=(18, 0, 0), cape=(8, 0, 0),
               drape=("scale", 1.04))
R3_CUT = lean(root=("loc", 0, 0, -1.6), pivot=(34, 0, 0), neck=(-16, 0, 0),
              upperarm_L=(-46, 0, -10), forearm_L=(-4, 0, 0), upperarm_R=(-46, 0, 10),
              forearm_R=(-4, 0, 0), thigh_L=(-58, 0, 0), shin_L=(34, 0, 0),
              thigh_R=(30, 0, 0), shin_R=(22, 0, 0), cape=(-54, 0, 0), cape_low=(-28, 0, 0),
              drape=("scale", 1.06))
R3_HOLD = dict(R3_CUT, upperarm_L=(-20, 0, -8), upperarm_R=(-20, 0, 8), pivot=(36, 0, 0),
               cape=(-46, 0, 0))
move("rake", 40000, [
    (STAND, CLOSED), (R1_WIND, ARMS), (R1_CUT, ARMS), (R1_FOLLOW, ARMS), (R2_WIND, ARMS),
    (R2_CUT, ARMS), (R2_FOLLOW, ARMS), (R3_WIND, OPEN), (R3_CUT, OPEN), (R3_HOLD, OPEN),
    (READY, ARMS), (STAND, CLOSED),
])

# latch: coil, the lunge, the catch, lifted overhead, slammed down ahead
LIFT = lean(root=("loc", 0, 0, 0.4), pivot=(-6, 0, 0), spine=(-10, 0, 0), neck=(8, 0, 0),
            upperarm_R=(-128, 0, 0), forearm_R=(-20, 0, 0), upperarm_L=(-30, 0, -30),
            forearm_L=(-40, 0, 0), thigh_L=(-16, 0, 0), shin_L=(10, 0, 0), cape=(10, 0, 0))
SLAM = lean(root=("loc", 0, 0, -1.6), pivot=(36, 0, 0), neck=(-18, 0, 0),
            upperarm_R=(-40, 0, 0), forearm_R=(-4, 0, 0), upperarm_L=(30, 0, -30),
            forearm_L=(-30, 0, 0), thigh_L=(-60, 0, 0), shin_L=(36, 0, 0), thigh_R=(30, 0, 0),
            shin_R=(22, 0, 0), cape=(-60, 0, 0), cape_low=(-30, 0, 0))
move("latch", 41000, [
    (STAND, CLOSED), (K.COIL, ARMS), (K.LUNGE, OPEN), (K.HOLD, OPEN), (K.HOLD2, OPEN),
    (LIFT, ARMS), (LIFT, ARMS), (SLAM, OPEN), (dict(SLAM, pivot=(30, 0, 0)), OPEN),
    (READY, ARMS), (STAND, CLOSED),
])

# heal hit: the 12-04 wind and rake, then the hand to the mouth while the wisps come home
DRINK = lean(root=("loc", 0, 0, 0.2), pivot=(-4, 0, 0), spine=(-8, 0, 0), neck=(10, 0, 0),
             upperarm_R=(-60, 0, 26), forearm_R=(-120, 0, 0), upperarm_L=(-10, 0, -10),
             forearm_L=(-30, 0, 0), cape=(6, 0, 0))
DRINK2 = dict(DRINK, neck=(14, 0, 0), spine=(-12, 0, 0), root=("loc", 0, 0, 0.5),
              drape=("scale", 1.04))
move("heal", 42000, [
    (STAND, CLOSED), (K.WIND, ARMS), (K.RAKE, OPEN), (K.RAKE, OPEN),
    (dict(K.RAKE, upperarm_R=(-80, 0, 0), pivot=(20, 0, 0)), OPEN), (READY, ARMS),
    (DRINK, ARMS), (DRINK2, ARMS), (DRINK2, ARMS), (DRINK, ARMS), (STAND, CLOSED),
])

# the hand drain, one arm (level 1) and both (level 2): the 12-04 reach kits, the palm pulsing
move("drain", 43000, [
    (STAND, CLOSED), (K.RISE, OPEN), (K.PALM, OPEN), (K.PALM_B, OPEN), (K.PALM, OPEN),
    (K.PALM_B, OPEN), (K.PALM, OPEN), (K.RISE, OPEN), (K.SETTLE, OPEN), (STAND, CLOSED),
])
move("drain2", 44000, [
    (STAND, CLOSED), (K.RISE, OPEN), (K.PALMS, OPEN), (K.PALMS_B, OPEN), (K.PALMS, OPEN),
    (K.PALMS_B, OPEN), (K.PALMS, OPEN), (K.RISE, OPEN), (K.SETTLE, OPEN), (STAND, CLOSED),
])

# bats: the flick of a wrist; the gather under the coat and the throw; the beckon; the summon
FLICK_IN = lean(pivot=(-2, 0, 0), upperarm_R=(-30, 0, -30), forearm_R=(-120, 0, 0),
                upperarm_L=(-10, 0, -8), cape=(2, 0, 0))
FLICK_OUT = lean(root=("loc", 0, 0, -0.3), pivot=(12, 0, 0), neck=(-6, 0, 0),
                 upperarm_R=(-96, 0, 16), forearm_R=(0, 0, 0), upperarm_L=(14, 0, -14),
                 cape=(-14, 0, 0))
FLICK_END = dict(FLICK_OUT, upperarm_R=(-80, 0, 30), forearm_R=(-20, 0, 0), pivot=(8, 0, 0))
move("flick", 45000, [
    (STAND, CLOSED), (FLICK_IN, ARMS), (FLICK_OUT, ARMS), (FLICK_END, ARMS), (READY, ARMS),
    (STAND, CLOSED),
])

GATHER = dict(K.HUNCH, root=("loc", 0, 0, -0.6), drape=("scale", 1.06))
GATHER2 = dict(K.HUNCH, root=("loc", 0, 0, -1.0), spine=(20, 0, 0), drape=("scale", 1.12))
THROW = lean(root=("loc", 0, 0, 0.6), pivot=(14, 0, 0), spine=(-6, 0, 0), neck=(-8, 0, 0),
             upperarm_L=(-90, 0, -50), forearm_L=(0, 0, 0), upperarm_R=(-90, 0, 50),
             forearm_R=(0, 0, 0), thigh_L=(-30, 0, 0), shin_L=(20, 0, 0), thigh_R=(14, 0, 0),
             cape=(-36, 0, 0), cape_low=(-20, 0, 0), drape=("scale", 1.1))
THROW2 = dict(THROW, upperarm_L=(-84, 0, -66), upperarm_R=(-84, 0, 66), pivot=(18, 0, 0),
              cape=(-40, 0, 0))
move("cloud", 46000, [
    (STAND, CLOSED), (GATHER, CLOSED), (GATHER2, CLOSED), (THROW, OPEN), (THROW2, OPEN),
    (THROW2, OPEN), (K.SETTLE, OPEN), (READY, ARMS), (STAND, CLOSED),
])

BECKON = lean(pivot=(8, 0, 0), neck=(-6, 0, 0), upperarm_R=(-100, 0, 6), forearm_R=(-50, 0, 0),
              upperarm_L=(-10, 0, -10), cape=(-10, 0, 0))
POINT = lean(root=("loc", 0, 0, -0.2), pivot=(14, 0, 0), neck=(-8, 0, 0),
             upperarm_R=(-94, 0, 0), forearm_R=(0, 0, 0), upperarm_L=(20, 0, -12),
             cape=(-16, 0, 0))
move("roost", 47000, [
    (STAND, CLOSED), (BECKON, ARMS), (POINT, ARMS), (POINT, ARMS), (READY, ARMS),
    (STAND, CLOSED),
])

SUMMON = lean(root=("loc", 0, 0, 1.2), spine=(-10, 0, 0), neck=(10, 0, 0),
              upperarm_L=(-128, 0, -20), forearm_L=(-30, 0, 0), upperarm_R=(-128, 0, 20),
              forearm_R=(-30, 0, 0), thigh_L=(-6, 0, -4), thigh_R=(-6, 0, 4), shin_L=(12, 0, 0),
              shin_R=(12, 0, 0), cape=(-8, 0, 0), drape=("scale", 1.06))
SUMMON2 = dict(SUMMON, root=("loc", 0, 0, 1.8), upperarm_L=(-122, 0, -34),
               upperarm_R=(-122, 0, 34), cape=(-14, 0, 0))
COMMAND = lean(root=("loc", 0, 0, 0.4), pivot=(16, 0, 0), neck=(-10, 0, 0),
               upperarm_R=(-100, 0, 0), forearm_R=(0, 0, 0), upperarm_L=(30, 0, -30),
               forearm_L=(-20, 0, 0), thigh_L=(-26, 0, 0), shin_L=(16, 0, 0),
               cape=(-30, 0, 0), cape_low=(-16, 0, 0))
move("carry", 48000, [
    (STAND, CLOSED), (READY, ARMS), (SUMMON, OPEN), (SUMMON2, OPEN), (SUMMON, OPEN),
    (COMMAND, OPEN), (COMMAND, OPEN), (K.SETTLE, OPEN), (STAND, CLOSED),
])

# blood: the lash over and back; sever pulls taut and cuts; bind clenches and tears apart;
# exsanguinate curls deep and bursts in the flare
LASH_UP = lean(root=("loc", 0, 0, 0.2), pivot=(-6, 0, 0), spine=(-8, 0, 0),
               upperarm_R=(40, 0, 0), forearm_R=(-100, 0, 0), upperarm_L=(-10, 0, -14),
               cape=(6, 0, 0))
LASH_CRACK = lean(root=("loc", 0, 0, -0.6), pivot=(20, 0, 0), neck=(-10, 0, 0),
                  upperarm_R=(-84, 0, 0), forearm_R=(0, 0, 0), upperarm_L=(24, 0, -14),
                  thigh_L=(-30, 0, 0), shin_L=(20, 0, 0), thigh_R=(16, 0, 0),
                  cape=(-22, 0, 0), cape_low=(-10, 0, 0))
LASH_LOW = dict(LASH_CRACK, upperarm_R=(-30, 0, 10), forearm_R=(-10, 0, 0), pivot=(24, 0, 0))
LASH_BACK = lean(root=("loc", 0, 0, -0.4), pivot=(10, 0, 0), upperarm_R=(-70, 0, 70),
                 forearm_R=(-20, 0, 0), upperarm_L=(10, 0, -10), cape=(-12, 0, 0))
LASH_ACROSS = lean(root=("loc", 0, 0, -0.6), pivot=(18, 0, 0), neck=(-8, 0, 0),
                   upperarm_R=(-90, 0, -40), forearm_R=(-10, 0, 0), upperarm_L=(20, 0, -10),
                   thigh_L=(-26, 0, 0), shin_L=(16, 0, 0), cape=(-20, 0, 0))
move("lash", 49000, [
    (STAND, CLOSED), (LASH_UP, ARMS), (LASH_CRACK, ARMS), (LASH_LOW, ARMS), (LASH_BACK, ARMS),
    (LASH_ACROSS, ARMS), (LASH_ACROSS, ARMS), (READY, ARMS), (STAND, CLOSED),
])

TAUT = lean(root=("loc", 0, 0, -0.4), pivot=(-12, 0, 0), spine=(-10, 0, 0), neck=(6, 0, 0),
            upperarm_R=(-50, 0, 10), forearm_R=(-110, 0, 0), upperarm_L=(-50, 0, -10),
            forearm_L=(-110, 0, 0), thigh_L=(-20, 0, 0), shin_L=(10, 0, 0), thigh_R=(20, 0, 0),
            cape=(10, 0, 0))
TAUT2 = dict(TAUT, pivot=(-16, 0, 0), spine=(-14, 0, 0), root=("loc", 0, 0, -0.7))
SEVER = lean(root=("loc", 0, 0, -0.8), pivot=(22, 0, 0), neck=(-10, 0, 0),
             upperarm_R=(-96, 0, 70), forearm_R=(0, 0, 0), upperarm_L=(-60, 0, -40),
             forearm_L=(-30, 0, 0), thigh_L=(-34, 0, 0), shin_L=(22, 0, 0), thigh_R=(20, 0, 0),
             cape=(-30, 0, 0), cape_low=(-16, 0, 0), drape=("scale", 1.04))
SEVER2 = dict(SEVER, upperarm_R=(-96, 0, 96), pivot=(24, 0, 0), cape=(-36, 0, 0))
move("sever", 50000, [
    (STAND, CLOSED), (READY, ARMS), (TAUT, ARMS), (TAUT2, ARMS), (TAUT2, ARMS), (SEVER, OPEN),
    (SEVER2, OPEN), (SEVER2, OPEN), (K.SETTLE, OPEN), (STAND, CLOSED),
])

CLENCH = lean(root=("loc", 0, 0, -0.3), pivot=(8, 0, 0), upperarm_R=(-90, 0, -16),
              forearm_R=(-30, 0, 0), upperarm_L=(-90, 0, 16), forearm_L=(-30, 0, 0),
              cape=(-8, 0, 0))
TEAR = lean(root=("loc", 0, 0, 0.3), pivot=(4, 0, 0), spine=(-6, 0, 0), neck=(-4, 0, 0),
            upperarm_R=(-70, 0, 80), forearm_R=(-10, 0, 0), upperarm_L=(-70, 0, -80),
            forearm_L=(-10, 0, 0), thigh_L=(-6, 0, -6), thigh_R=(-6, 0, 6), cape=(-16, 0, 0),
            drape=("scale", 1.08))
move("bind", 51000, [
    (STAND, CLOSED), (CLENCH, ARMS), (CLENCH, ARMS), (TEAR, OPEN), (TEAR, OPEN), (TEAR, OPEN),
    (K.SETTLE, OPEN), (STAND, CLOSED), (LASH_UP, ARMS), (LASH_CRACK, ARMS), (LASH_LOW, ARMS),
    (READY, ARMS), (STAND, CLOSED),
])

DEEP = dict(K.HUNCH, root=("loc", 0, 0, -1.3), spine=(22, 0, 0), neck=(-12, 0, 0),
            upperarm_L=(-40, 0, -12), upperarm_R=(-40, 0, 12), forearm_L=(-80, 0, 0),
            forearm_R=(-80, 0, 0), cape=(18, 0, 0))
BILLOW = dict(K.FLARE, root=("loc", 0, 0, 3.4), spine=(-12, 0, 0), upperarm_L=(0, 0, -108),
              upperarm_R=(0, 0, 108), cape=(-36, 0, 0), drape=("scale", 1.14))
move("burst", 52000, [
    (STAND, CLOSED), (K.HUNCH, CLOSED), (DEEP, CLOSED), (DEEP, CLOSED), (K.FLARE, OPEN),
    (BILLOW, OPEN), (BILLOW, OPEN), (K.SETTLE, OPEN), (STAND, CLOSED),
], "down")

# shadow: one backhand swipe (the shadow repeats it); the sink and the rise with an uppercut;
# the wing beat: crouch, rise, wings up, the beat down, the hang, the landing
SWIPE_IN = lean(pivot=(-2, 0, 0), upperarm_R=(-60, 0, -50), forearm_R=(-60, 0, 0),
                upperarm_L=(-10, 0, -10), cape=(4, 0, 0))
SWIPE = lean(root=("loc", 0, 0, -0.6), pivot=(18, 0, 0), neck=(-8, 0, 0),
             upperarm_R=(-96, 0, 60), forearm_R=(0, 0, 0), upperarm_L=(20, 0, -14),
             thigh_L=(-28, 0, 0), shin_L=(18, 0, 0), cape=(-22, 0, 0), cape_low=(-12, 0, 0))
SWIPE_END = dict(SWIPE, upperarm_R=(-70, 0, 90), pivot=(14, 0, 0), cape=(-18, 0, 0))
move("swipe", 53000, [
    (STAND, CLOSED), (SWIPE_IN, ARMS), (SWIPE, ARMS), (SWIPE_END, ARMS), (READY, ARMS),
    (STAND, CLOSED),
])

SINK = dict(K.HUNCH, root=("loc", 0, 0, -1.4), spine=(18, 0, 0))
UPPER = lean(root=("loc", 0, 0, 1.0), pivot=(10, 0, 0), spine=(-6, 0, 0), neck=(-6, 0, 0),
             upperarm_R=(-130, 0, 0), forearm_R=(-10, 0, 0), upperarm_L=(20, 0, -20),
             thigh_L=(-30, 0, 0), shin_L=(30, 0, 0), cape=(-26, 0, 0), cape_low=(-14, 0, 0))
move("sink", 54000, [
    (STAND, CLOSED), (K.HUNCH, CLOSED), (SINK, CLOSED), (SINK, CLOSED), (SINK, CLOSED),
    (UPPER, ARMS), (dict(UPPER, root=("loc", 0, 0, 0.4)), ARMS), (READY, ARMS),
    (STAND, CLOSED),
])

CROUCH = dict(K.HUNCH, root=("loc", 0, 0, -1.0), thigh_L=(-30, 0, -4), thigh_R=(-30, 0, 4),
              shin_L=(50, 0, 0), shin_R=(50, 0, 0))
LEGS_HANG = dict(thigh_L=(-8, 0, -5), thigh_R=(-8, 0, 5), shin_L=(22, 0, 0), shin_R=(22, 0, 0))
WINGS_UP = lean(root=("loc", 0, 0, 2.6), spine=(-8, 0, 0), neck=(4, 0, 0),
                upperarm_L=(0, 0, -158), upperarm_R=(0, 0, 158), forearm_L=(0, 0, -10),
                forearm_R=(0, 0, 10), cape=(-30, 0, 0), drape=("scale", 1.12), **LEGS_HANG)
WINGS_OPEN = dict(WINGS_UP, upperarm_L=(0, 0, -118), upperarm_R=(0, 0, 118),
                  root=("loc", 0, 0, 3.4))
BEAT = lean(root=("loc", 0, 0, 5.4), spine=(6, 0, 0), neck=(-6, 0, 0),
            upperarm_L=(0, 0, -66), upperarm_R=(0, 0, 66), forearm_L=(0, 0, 24),
            forearm_R=(0, 0, -24), cape=(-12, 0, 0), cape_low=(-20, 0, 0),
            drape=("scale", 1.08), **LEGS_HANG)
HANG = dict(WINGS_OPEN, root=("loc", 0, 0, 5.0), upperarm_L=(0, 0, -100),
            upperarm_R=(0, 0, 100))
move("wingbeat", 55000, [
    (STAND, CLOSED), (CROUCH, CLOSED), (WINGS_UP, OPEN), (WINGS_OPEN, OPEN), (BEAT, OPEN),
    (BEAT, OPEN), (HANG, OPEN), (dict(HANG, root=("loc", 0, 0, 3.0)), OPEN), (K.SETTLE, OPEN),
    (STAND, CLOSED),
], "down")
SHOTS.append(("set_walk", "walk", "right", [V.WALK + 8 * i for i in range(6)], CLOSED))
