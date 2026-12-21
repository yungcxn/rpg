# the vampire weapon sets' moves (vampire-weapon-ideas round 3, page mockups): kits.py's rig and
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

# the latched bite: coil, the lunge, the catch, the mob raised to the mouth, the bite and its
# shake, then shoved off
RAISE = lean(root=("loc", 0, 0, -0.2), pivot=(6, 0, 0), neck=(-6, 0, 0),
             upperarm_R=(-70, 0, 20), forearm_R=(-70, 0, 0), upperarm_L=(-44, 0, -20),
             forearm_L=(-56, 0, 0), thigh_L=(-20, 0, 0), shin_L=(14, 0, 0), cape=(-10, 0, 0))
BITE = dict(RAISE, root=("loc", 0, 0, -0.6), pivot=(14, 0, 0), spine=(4, 0, 0),
            neck=(-22, 0, 0), cape=(-16, 0, 0))
BITE2 = dict(BITE, neck=(-26, 0, 0), pivot=(16, 0, 0), cape=(-20, 0, 0))
SHOVE = lean(root=("loc", 0, 0, -0.4), pivot=(-6, 0, 0), spine=(-6, 0, 0), neck=(8, 0, 0),
             upperarm_R=(-84, 0, 10), forearm_R=(-6, 0, 0), upperarm_L=(-20, 0, -20),
             forearm_L=(-30, 0, 0), thigh_R=(20, 0, 0), cape=(10, 0, 0), cape_low=(6, 0, 0))
move("bite", 41000, [
    (STAND, CLOSED), (K.COIL, ARMS), (K.LUNGE, OPEN), (K.HOLD, OPEN), (RAISE, ARMS),
    (BITE, ARMS), (BITE2, ARMS), (SHOVE, ARMS), (READY, ARMS), (STAND, CLOSED),
])

# the hand drain, one arm (level 1) and both (level 2): the 12-04 reach kits, the palm pulsing
move("drain", 43000, [
    (STAND, CLOSED), (K.RISE, OPEN), (K.PALM, OPEN), (K.PALM_B, OPEN), (K.PALM, OPEN),
    (K.PALM_B, OPEN), (K.PALM, OPEN), (K.RISE, OPEN), (K.SETTLE, OPEN), (STAND, CLOSED),
])
# level 2 (round 4 verdict: the hands must differ far more): lifted off the ground, both arms
# thrown up and wide, claws spread, legs hanging, the cape spread out behind
HOVER_RISE = lean(root=("loc", 0, 0, 0.8), pivot=(4, 0, 0), neck=(-4, 0, 0),
                  upperarm_R=(-70, 0, 10), forearm_R=(-40, 0, 0), upperarm_L=(-60, 0, -10),
                  forearm_L=(-40, 0, 0), cape=(-30, 0, 0), drape=("scale", 1.08))
HOVER = lean(root=("loc", 0, 0, 2.4), pivot=(3, 0, 0), spine=(-4, 0, 0), neck=(-8, 0, 0),
             upperarm_R=(-104, 0, 10), forearm_R=(0, 0, 0), upperarm_L=(-76, 0, -10),
             forearm_L=(0, 0, 0), thigh_L=(-6, 0, -3), shin_L=(16, 0, 0), thigh_R=(-2, 0, 3),
             shin_R=(12, 0, 0), cape=(-56, 0, 0), cape_low=(-34, 0, 0), drape=("scale", 1.16))
HOVER_B = dict(HOVER, root=("loc", 0, 0, 2.9), upperarm_R=(-110, 0, 12),
               upperarm_L=(-72, 0, -12), cape=(-62, 0, 0), cape_low=(-40, 0, 0),
               drape=("scale", 1.2))
move("drain2", 44000, [
    (STAND, CLOSED), (HOVER_RISE, OPEN), (HOVER, OPEN), (HOVER_B, OPEN), (HOVER, OPEN),
    (HOVER_B, OPEN), (HOVER, OPEN), (HOVER_RISE, OPEN), (K.SETTLE, OPEN), (STAND, CLOSED),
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
move("point", 47000, [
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
move("canopy", 48000, [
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

# the coat wings (round 7: "why is the vampire not opening his coat? i can still see his
# collar"): the hands take the coat at the chest and fling it open, the coat (cloak, hem,
# mantle, collar) is gone from the body, it is the wings px page draws from the shoulders;
# the body stands slim, arms free; one beat leans him into the throw, the coat closes again
COAT = ["cloak", "cloak_in", "hem", "mantle", "collar", "collar_in", "collar_point.L",
        "collar_point.R", "collar_point_in.L", "collar_point_in.R"]
COATLESS = V.WINGS + COAT
GRIP = lean(root=("loc", 0, 0, -0.3), spine=(-4, 0, 0), upperarm_L=(-40, 0, -10),
            upperarm_R=(-40, 0, 10), forearm_L=(-110, 0, 0), forearm_R=(-110, 0, 0),
            cape=(4, 0, 0))
FLING = lean(root=("loc", 0, 0, 0.2), spine=(-10, 0, 0), neck=(4, 0, 0),
             upperarm_L=(30, 0, -35), upperarm_R=(30, 0, 35), forearm_L=(-20, 0, 0),
             forearm_R=(-20, 0, 0))
HOLD_W = lean(root=("loc", 0, 0, -0.4), pivot=(4, 0, 0), spine=(-6, 0, 0),
              upperarm_L=(20, 0, -30), upperarm_R=(20, 0, 30), forearm_L=(-40, 0, 0),
              forearm_R=(-40, 0, 0), thigh_L=(-14, 0, 0), shin_L=(10, 0, 0))
DRAW_W = dict(HOLD_W, pivot=(-6, 0, 0), spine=(-10, 0, 0), upperarm_L=(40, 0, -30),
              upperarm_R=(40, 0, 30))
BEAT_W = lean(root=("loc", 0, 0, -0.6), pivot=(18, 0, 0), spine=(6, 0, 0), neck=(-10, 0, 0),
              upperarm_L=(-50, 0, -15), upperarm_R=(-50, 0, 15), forearm_L=(-20, 0, 0),
              forearm_R=(-20, 0, 0), thigh_L=(-30, 0, 0), shin_L=(20, 0, 0),
              thigh_R=(14, 0, 0), shin_R=(8, 0, 0))
FOLLOW_W = dict(BEAT_W, pivot=(12, 0, 0), upperarm_L=(-20, 0, -10), upperarm_R=(-20, 0, 10),
                forearm_L=(-40, 0, 0), forearm_R=(-40, 0, 0))

# round 13: "bring the player a bit in action he just sadly stands there": the rope is lashed
# back with his whole body, the crack jolts him upright, he rises as it unrolls, then sinks into
# a crouch gathering the charge in two steps
LASH_W = lean(root=("loc", 0, 0, -0.5), pivot=(16, 0, 0), spine=(8, 0, 0), neck=(-14, 0, 0),
              upperarm_L=(70, 0, -25), upperarm_R=(70, 0, 25), forearm_L=(-10, 0, 0),
              forearm_R=(-10, 0, 0), thigh_L=(-26, 0, 0), shin_L=(18, 0, 0),
              thigh_R=(20, 0, 0), shin_R=(12, 0, 0))
CRACK_W = lean(root=("loc", 0, 0, 0.3), pivot=(-6, 0, 0), spine=(-14, 0, 0), neck=(-8, 0, 0),
               upperarm_L=(45, 0, -35), upperarm_R=(45, 0, 35), forearm_L=(-30, 0, 0),
               forearm_R=(-30, 0, 0), thigh_L=(-10, 0, 0), shin_L=(6, 0, 0))
SPREAD_W = lean(root=("loc", 0, 0, 0.6), pivot=(2, 0, 0), spine=(-10, 0, 0), neck=(-6, 0, 0),
                upperarm_L=(10, 0, -75), upperarm_R=(10, 0, 75), forearm_L=(-25, 0, 0),
                forearm_R=(-25, 0, 0))
GATHER_W = lean(root=("loc", 0, 0, -1.0), pivot=(10, 0, 0), spine=(10, 0, 0), neck=(-12, 0, 0),
                upperarm_L=(25, 0, -40), upperarm_R=(25, 0, 40), forearm_L=(-60, 0, 0),
                forearm_R=(-60, 0, 0), thigh_L=(-30, 0, 0), shin_L=(30, 0, 0),
                thigh_R=(-12, 0, 0), shin_R=(24, 0, 0))
GATHER_DEEP = dict(GATHER_W, root=("loc", 0, 0, -1.4), spine=(16, 0, 0), neck=(-16, 0, 0),
                   forearm_L=(-80, 0, 0), forearm_R=(-80, 0, 0), thigh_L=(-40, 0, 0),
                   shin_L=(40, 0, 0), thigh_R=(-18, 0, 0), shin_R=(32, 0, 0))
# round 13: "between frame 11 and 12 we need more detailing its just jumping to the normal
# idle": the coat lands on his back swung out behind, sways forward past him, he sets the
# collar with one hand and tugs it straight
COAT_ON = lean(root=("loc", 0, 0, 0.3), pivot=(4, 0, 0), spine=(-6, 0, 0), neck=(-4, 0, 0),
               upperarm_L=(35, 0, -20), upperarm_R=(35, 0, 20), forearm_L=(-20, 0, 0),
               forearm_R=(-20, 0, 0), cape=(30, 0, 0), cape_low=(18, 0, 0),
               drape=("scale", 1.08))
SWAY_ON = lean(root=("loc", 0, 0, -0.4), pivot=(2, 0, 0), spine=(4, 0, 0),
               upperarm_L=(10, 0, -8), upperarm_R=(10, 0, 8), forearm_L=(-15, 0, 0),
               forearm_R=(-15, 0, 0), cape=(-8, 0, 0), cape_low=(-10, 0, 0),
               drape=("scale", 1.03))
COLLAR = lean(root=("loc", 0, 0, 0.1), spine=(-4, 0, 0), neck=(-8, 0, 0),
              upperarm_R=(-55, 0, 20), forearm_R=(-125, 0, 0), upperarm_L=(5, 0, -6),
              cape=(6, 0, 0), cape_low=(4, 0, 0))
TUG = lean(root=("loc", 0, 0, -0.1), neck=(2, 0, 0), upperarm_R=(-40, 0, 14),
           forearm_R=(-100, 0, 0), cape=(-2, 0, 0), cape_low=(-2, 0, 0))


def mix(a, b, u):
    pa, pb = V.pose(**a), V.pose(**b)
    out = {}
    for k, va in pa.items():
        vb = pb[k]
        head = va[:1] if isinstance(va[0], str) else ()
        out[k.replace(".L", "_L").replace(".R", "_R")] = head + tuple(
            x + (y - x) * u for x, y in zip(va[len(head):], vb[len(head):]))
    return out


# round 11: "after the attack not back to wings but the coat thrown around the body and re
# worn": from the stroke's follow through he settles into the coat thrown round him (the cloak
# px page draws over his front), then stands
move("wingshot", 55000, [
    (STAND, CLOSED), (GRIP, V.WINGS), (FLING, COATLESS), (HOLD_W, COATLESS),
    (DRAW_W, COATLESS), (BEAT_W, COATLESS), (FOLLOW_W, COATLESS),
    (mix(FOLLOW_W, K.SETTLE, 0.5), COATLESS), (K.SETTLE, CLOSED),
    (mix(K.SETTLE, STAND, 0.5), CLOSED), (STAND, CLOSED),
    (LASH_W, COATLESS), (CRACK_W, COATLESS), (SPREAD_W, COATLESS), (GATHER_W, COATLESS),
    (COAT_ON, CLOSED), (SWAY_ON, CLOSED), (COLLAR, CLOSED), (TUG, CLOSED),
    (mix(TUG, STAND, 0.5), CLOSED), (GATHER_DEEP, COATLESS),
])

# bats: the ward (the coat lifted, the bats whirl round); the bomb (cupped, wound back, tossed);
# the vortex twirl; the rush (crouched, burst wide into the colony, reformed); the great bat
WARD = lean(root=("loc", 0, 0, 0.4), spine=(-6, 0, 0), upperarm_L=(-40, 0, -60),
            upperarm_R=(-40, 0, 60), forearm_L=(-40, 0, 0), forearm_R=(-40, 0, 0),
            cape=(-10, 0, 0), drape=("scale", 1.08))
WARD2 = dict(WARD, upperarm_L=(-30, 0, -80), upperarm_R=(-30, 0, 80), root=("loc", 0, 0, 0.7),
             drape=("scale", 1.12))
move("ward", 56000, [
    (STAND, CLOSED), (K.HUNCH, CLOSED), (WARD, OPEN), (WARD2, OPEN), (WARD, OPEN),
    (K.SETTLE, OPEN), (STAND, CLOSED),
])
CUP = lean(root=("loc", 0, 0, -0.3), pivot=(4, 0, 0), upperarm_R=(-60, 0, 10),
           forearm_R=(-60, 0, 0), upperarm_L=(-60, 0, -10), forearm_L=(-60, 0, 0),
           cape=(-4, 0, 0))
WIND_BACK = lean(root=("loc", 0, 0, -0.2), pivot=(-10, 0, 0), spine=(-8, 0, 0),
                 upperarm_R=(50, 0, 10), forearm_R=(-60, 0, 0), upperarm_L=(-60, 0, -10),
                 forearm_L=(-20, 0, 0), thigh_R=(16, 0, 0), cape=(8, 0, 0))
TOSS = lean(root=("loc", 0, 0, -0.4), pivot=(16, 0, 0), neck=(-6, 0, 0),
            upperarm_R=(-120, 0, 0), forearm_R=(-10, 0, 0), upperarm_L=(20, 0, -14),
            thigh_L=(-26, 0, 0), shin_L=(18, 0, 0), cape=(-20, 0, 0), cape_low=(-10, 0, 0))
TOSS_END = dict(TOSS, upperarm_R=(-90, 0, 10), pivot=(12, 0, 0))
move("bomb", 57000, [
    (STAND, CLOSED), (CUP, ARMS), (WIND_BACK, ARMS), (TOSS, ARMS), (TOSS_END, ARMS),
    (READY, ARMS), (STAND, CLOSED),
])
TWIRL = dict(POINT, forearm_R=(-34, 0, 0), upperarm_R=(-104, 0, 10))
move("vortex", 58000, [
    (STAND, CLOSED), (BECKON, ARMS), (POINT, ARMS), (TWIRL, ARMS), (READY, ARMS),
    (STAND, CLOSED),
])
CROUCH_S = lean(root=("loc", 0, 0, -1.0), pivot=(20, 0, 0), spine=(10, 0, 0),
                upperarm_L=(-20, 0, -30), upperarm_R=(-20, 0, 30), cape=(-10, 0, 0),
                drape=("scale", 1.1), thigh_L=(-40, 0, 0), shin_L=(40, 0, 0),
                thigh_R=(10, 0, 0), shin_R=(30, 0, 0))
SPRAY = lean(root=("loc", 0, 0, 0.4), pivot=(30, 0, 0), upperarm_L=(0, 0, -90),
             upperarm_R=(0, 0, 90), cape=(-40, 0, 0), drape=("scale", 1.15))
REFORM = dict(SPRAY, pivot=(10, 0, 0), root=("loc", 0, 0, 0.8))
move("rush", 59000, [
    (STAND, CLOSED), (CROUCH_S, CLOSED), (SPRAY, OPEN), (REFORM, OPEN), (K.SETTLE, OPEN),
    (STAND, CLOSED),
])
FLING = lean(root=("loc", 0, 0, 0.6), pivot=(20, 0, 0), upperarm_L=(-90, 0, -40),
             upperarm_R=(-90, 0, 40), cape=(-40, 0, 0), drape=("scale", 1.12),
             thigh_L=(-30, 0, 0), shin_L=(20, 0, 0))
FLING2 = dict(FLING, upperarm_L=(-80, 0, -60), upperarm_R=(-80, 0, 60), pivot=(24, 0, 0))
move("greatbat", 60000, [
    (STAND, CLOSED), (GATHER, CLOSED), (GATHER2, CLOSED), (FLING, OPEN), (FLING2, OPEN),
    (K.SETTLE, OPEN), (STAND, CLOSED),
])

# blood: the heave (grip, haul back); the fist raised and slammed down; the lasso overhead and
# its wide sweep; the lance drawn and thrown; the web (arms spread wide, then hauled taut)
GRIP = lean(pivot=(8, 0, 0), upperarm_R=(-90, 0, -10), forearm_R=(-20, 0, 0),
            upperarm_L=(-90, 0, 10), forearm_L=(-20, 0, 0), cape=(-6, 0, 0))
HEAVE = lean(root=("loc", 0, 0, -0.6), pivot=(-18, 0, 0), spine=(-12, 0, 0), neck=(8, 0, 0),
             upperarm_R=(-30, 0, 10), forearm_R=(-100, 0, 0), upperarm_L=(-30, 0, -10),
             forearm_L=(-100, 0, 0), thigh_L=(-30, 0, 0), shin_L=(20, 0, 0),
             thigh_R=(30, 0, 0), cape=(14, 0, 0))
HEAVE2 = dict(HEAVE, pivot=(-24, 0, 0), spine=(-16, 0, 0), root=("loc", 0, 0, -0.9))
move("heave", 61000, [
    (STAND, CLOSED), (GRIP, ARMS), (HEAVE, ARMS), (HEAVE2, ARMS), (READY, ARMS),
    (STAND, CLOSED),
])
FIST_UP = lean(root=("loc", 0, 0, 0.3), spine=(-6, 0, 0), neck=(4, 0, 0),
               upperarm_R=(-150, 0, 0), forearm_R=(-30, 0, 0), upperarm_L=(10, 0, -10),
               cape=(4, 0, 0))
SLAM_FIST = lean(root=("loc", 0, 0, -1.0), pivot=(30, 0, 0), spine=(14, 0, 0),
                 upperarm_R=(-40, 0, 0), forearm_R=(0, 0, 0), upperarm_L=(20, 0, -20),
                 thigh_L=(-40, 0, 0), shin_L=(30, 0, 0), thigh_R=(20, 0, 0), cape=(-30, 0, 0),
                 cape_low=(-14, 0, 0))
move("slam", 62000, [
    (STAND, CLOSED), (READY, ARMS), (FIST_UP, ARMS), (SLAM_FIST, ARMS), (K.SETTLE, OPEN),
    (STAND, CLOSED),
])
LASSO = lean(root=("loc", 0, 0, 0.2), upperarm_R=(-160, 0, 20), forearm_R=(-20, 0, 0),
             upperarm_L=(10, 0, -10), cape=(-4, 0, 0))
LASSO2 = dict(LASSO, upperarm_R=(-150, 0, -20), forearm_R=(-40, 0, 0), pivot=(4, 0, 0))
SWEEP = lean(root=("loc", 0, 0, -0.4), pivot=(10, 0, 0), upperarm_R=(-90, 0, 70),
             upperarm_L=(20, 0, -10), cape=(-20, 0, 0), thigh_L=(-20, 0, 0), shin_L=(14, 0, 0))
move("reel", 63000, [
    (STAND, CLOSED), (READY, ARMS), (LASSO, ARMS), (LASSO2, ARMS), (SWEEP, ARMS),
    (LASH_ACROSS, ARMS), (STAND, CLOSED),
])
DRAW = lean(root=("loc", 0, 0, -0.2), pivot=(-14, 0, 0), spine=(-10, 0, 0),
            upperarm_R=(60, 0, 10), forearm_R=(-30, 0, 0), upperarm_L=(-80, 0, -10),
            forearm_L=(-10, 0, 0), thigh_R=(16, 0, 0), cape=(10, 0, 0))
HURL = lean(root=("loc", 0, 0, -0.6), pivot=(26, 0, 0), neck=(-8, 0, 0),
            upperarm_R=(-110, 0, 0), upperarm_L=(30, 0, -10), thigh_L=(-36, 0, 0),
            shin_L=(22, 0, 0), thigh_R=(22, 0, 0), cape=(-30, 0, 0), cape_low=(-16, 0, 0))
move("lance", 64000, [
    (STAND, CLOSED), (READY, ARMS), (DRAW, ARMS), (HURL, ARMS), (LASH_LOW, ARMS),
    (STAND, CLOSED),
])
SPREAD = lean(root=("loc", 0, 0, 0.4), spine=(-8, 0, 0), upperarm_L=(-60, 0, -80),
              upperarm_R=(-60, 0, 80), cape=(-16, 0, 0), drape=("scale", 1.08))
move("web", 65000, [
    (STAND, CLOSED), (READY, ARMS), (SPREAD, OPEN), (TAUT, ARMS), (TAUT2, ARMS),
    (K.SETTLE, OPEN), (STAND, CLOSED),
])

# shadow light sets: kneel with a palm on the ground; the low fling; arms low and wide; the
# horizontal reap; the yank back; both palms pushed out
KNEEL = lean(root=("loc", 0, 0, -1.4), pivot=(24, 0, 0), spine=(16, 0, 0),
             upperarm_R=(-40, 0, 0), upperarm_L=(10, 0, -20), forearm_L=(-30, 0, 0),
             thigh_L=(-70, 0, 0), shin_L=(70, 0, 0), thigh_R=(20, 0, 0), shin_R=(80, 0, 0),
             cape=(-10, 0, 0))
move("kneel", 66000, [
    (STAND, CLOSED), (K.HUNCH, CLOSED), (KNEEL, ARMS), (READY, ARMS), (STAND, CLOSED),
])
LOW_FLING = lean(root=("loc", 0, 0, -0.6), pivot=(22, 0, 0), upperarm_R=(-60, 0, 20),
                 upperarm_L=(20, 0, -10), thigh_L=(-30, 0, 0), shin_L=(20, 0, 0),
                 cape=(-20, 0, 0))
LOW_WIDE = lean(root=("loc", 0, 0, -0.4), spine=(6, 0, 0), upperarm_L=(-30, 0, -60),
                upperarm_R=(-30, 0, 60), cape=(-10, 0, 0), drape=("scale", 1.06))
REAP_OUT = lean(root=("loc", 0, 0, -0.6), pivot=(10, 0, 0), upperarm_R=(-90, 0, 80),
                cape=(-16, 0, 0), thigh_L=(-20, 0, 0), shin_L=(20, 0, 0))
REAP_BACK = lean(root=("loc", 0, 0, -0.6), pivot=(14, 0, 0), upperarm_R=(-90, 0, -30),
                 forearm_R=(-10, 0, 0), cape=(-10, 0, 0))
YANK = lean(root=("loc", 0, 0, -0.2), pivot=(-14, 0, 0), spine=(-10, 0, 0),
            upperarm_R=(-20, 0, 10), forearm_R=(-110, 0, 0), cape=(10, 0, 0), thigh_R=(20, 0, 0))
PUSH = lean(root=("loc", 0, 0, -0.4), pivot=(20, 0, 0), upperarm_L=(-90, 0, -6),
            upperarm_R=(-90, 0, 6), thigh_L=(-30, 0, 0), shin_L=(20, 0, 0), cape=(-30, 0, 0))
move("shade", 67000, [
    (STAND, CLOSED), (LOW_FLING, ARMS), (LOW_WIDE, OPEN), (REAP_OUT, ARMS), (REAP_BACK, ARMS),
    (YANK, ARMS), (PUSH, ARMS), (READY, ARMS),
])

# blood magic: the palm raised from low; the palm cut and the hands spread; the side nova
PALM_LOW = lean(pivot=(10, 0, 0), upperarm_R=(-40, 0, 10), forearm_R=(-40, 0, 0),
                cape=(-4, 0, 0))
LIFTUP = lean(root=("loc", 0, 0, 0.4), spine=(-6, 0, 0), upperarm_R=(-140, 0, 10),
              forearm_R=(-20, 0, 0), cape=(-8, 0, 0))
CUT = lean(upperarm_R=(-60, 0, 10), forearm_R=(-80, 0, 0), upperarm_L=(-60, 0, -10),
           forearm_L=(-80, 0, 0), neck=(-6, 0, 0))
move("magic", 68000, [
    (STAND, CLOSED), (PALM_LOW, ARMS), (LIFTUP, ARMS), (CUT, ARMS), (SPREAD, OPEN),
    (PUSH, ARMS), (K.HUNCH, CLOSED), (DEEP, CLOSED), (K.FLARE, OPEN), (BILLOW, OPEN),
    (K.SETTLE, OPEN), (READY, ARMS),
])
SHOTS.append(("set_walk", "walk", "right", [V.WALK + 8 * i for i in range(6)], CLOSED))

# round 4: the leaping bite clinging on the shell (a) or fully in the air (b); the vein torn out
# of a heavy mob (the strain, the slip, the rip) and the haul up and slam of a light one; the
# blood sword conducted by the hand
LEAP = lean(root=("loc", 0, 0, 0.4), pivot=(60, 0, 0), neck=(-34, 0, 0),
            upperarm_R=(-70, 0, 6), forearm_R=(-10, 0, 0), upperarm_L=(-64, 0, -6),
            forearm_L=(-10, 0, 0), thigh_L=(60, 0, 0), shin_L=(50, 0, 0), thigh_R=(74, 0, 0),
            shin_R=(30, 0, 0), cape=(-60, 0, 0), cape_low=(-30, 0, 0), drape=("scale", 1.08))
CLING = lean(root=("loc", 0, 0, 0.2), pivot=(64, 0, 0), neck=(-40, 0, 0),
             upperarm_R=(-70, 0, 10), forearm_R=(-30, 0, 0), upperarm_L=(-70, 0, -10),
             forearm_L=(-30, 0, 0), thigh_L=(-60, 0, 0), shin_L=(100, 0, 0),
             thigh_R=(-50, 0, 0), shin_R=(100, 0, 0), cape=(-50, 0, 0), cape_low=(-30, 0, 0))
CLING_BITE = dict(CLING, neck=(-12, 0, 0), pivot=(70, 0, 0), cape=(-56, 0, 0))
CLING_BITE2 = dict(CLING, neck=(-2, 0, 0), pivot=(74, 0, 0), cape=(-44, 0, 0))
KICK = lean(root=("loc", 0, 0, 0.6), pivot=(-30, 0, 0), spine=(-10, 0, 0), neck=(10, 0, 0),
            upperarm_R=(30, 0, 20), forearm_R=(-20, 0, 0), upperarm_L=(30, 0, -20),
            forearm_L=(-20, 0, 0), thigh_L=(-80, 0, 0), shin_L=(10, 0, 0), thigh_R=(-60, 0, 0),
            shin_R=(30, 0, 0), cape=(30, 0, 0), cape_low=(14, 0, 0))
move("leap_cling", 69000, [
    (STAND, CLOSED), (K.COIL, ARMS), (LEAP, ARMS), (CLING, ARMS), (CLING_BITE, ARMS),
    (CLING_BITE2, ARMS), (KICK, ARMS), (CROUCH, ARMS), (READY, ARMS), (STAND, CLOSED),
])

UP_W = lean(root=("loc", 0, 0, 1.0), pivot=(20, 0, 0), spine=(-10, 0, 0),
            upperarm_L=(-30, 0, -120), upperarm_R=(-30, 0, 120), forearm_L=(0, 0, -10),
            forearm_R=(0, 0, 10), thigh_L=(-50, 0, 0), shin_L=(80, 0, 0), thigh_R=(-20, 0, 0),
            shin_R=(60, 0, 0), cape=(-40, 0, 0), drape=("scale", 1.12))
APEX_W = dict(UP_W, pivot=(40, 0, 0), neck=(-20, 0, 0), upperarm_L=(-60, 0, -140),
              upperarm_R=(-60, 0, 140), cape=(-50, 0, 0))
DIVE = lean(pivot=(70, 0, 0), neck=(-44, 0, 0), upperarm_R=(-70, 0, 30),
            forearm_R=(-20, 0, 0), upperarm_L=(-64, 0, -30), forearm_L=(-20, 0, 0),
            thigh_L=(60, 0, 0), shin_L=(40, 0, 0), thigh_R=(74, 0, 0), shin_R=(20, 0, 0),
            cape=(-70, 0, 0), cape_low=(-40, 0, 0), drape=("scale", 1.1))
AIR_BITE = dict(DIVE, neck=(-20, 0, 0), upperarm_R=(-40, 0, 20), upperarm_L=(-40, 0, -20),
                forearm_R=(-60, 0, 0), forearm_L=(-60, 0, 0))
PULL_UP = lean(root=("loc", 0, 0, 0.6), pivot=(10, 0, 0), spine=(-14, 0, 0), neck=(-10, 0, 0),
               upperarm_L=(-20, 0, -110), upperarm_R=(-20, 0, 110), thigh_L=(-60, 0, 0),
               shin_L=(70, 0, 0), thigh_R=(-60, 0, 0), shin_R=(70, 0, 0), cape=(-30, 0, 0),
               drape=("scale", 1.1))
move("leap_air", 70000, [
    (STAND, CLOSED), (K.COIL, ARMS), (UP_W, OPEN), (APEX_W, OPEN), (DIVE, OPEN),
    (AIR_BITE, OPEN), (PULL_UP, OPEN), (CROUCH, ARMS), (READY, ARMS), (STAND, CLOSED),
])

SLIP = lean(root=("loc", 0, 0, -0.6), pivot=(26, 0, 0), neck=(-12, 0, 0),
            upperarm_R=(-100, 0, 6), forearm_R=(0, 0, 0), upperarm_L=(-100, 0, -6),
            forearm_L=(0, 0, 0), thigh_L=(-40, 0, 0), shin_L=(30, 0, 0), thigh_R=(30, 0, 0),
            shin_R=(10, 0, 0), cape=(-20, 0, 0))
BRACE = dict(HEAVE2, pivot=(-30, 0, 0), spine=(-20, 0, 0), root=("loc", 0, 0, -1.1),
             thigh_L=(-50, 0, 0), shin_L=(10, 0, 0), thigh_R=(40, 0, 0), shin_R=(40, 0, 0))
RIP = lean(root=("loc", 0, 0, 0.2), pivot=(-40, 0, 0), spine=(-16, 0, 0), neck=(10, 0, 0),
           upperarm_R=(-170, 0, 30), forearm_R=(-10, 0, 0), upperarm_L=(-160, 0, -30),
           forearm_L=(-10, 0, 0), thigh_L=(-70, 0, 0), shin_L=(20, 0, 0), thigh_R=(20, 0, 0),
           shin_R=(30, 0, 0), cape=(40, 0, 0), cape_low=(20, 0, 0))
STAGGER = dict(READY, pivot=(-12, 0, 0), spine=(-6, 0, 0), thigh_R=(24, 0, 0))
move("tear", 71000, [
    (STAND, CLOSED), (GRIP, ARMS), (HEAVE, ARMS), (HEAVE2, ARMS), (SLIP, ARMS), (BRACE, ARMS),
    (RIP, ARMS), (STAGGER, ARMS), (READY, ARMS), (STAND, CLOSED),
])

HAUL = lean(root=("loc", 0, 0, 0.6), pivot=(-18, 0, 0), spine=(-12, 0, 0), neck=(6, 0, 0),
            upperarm_R=(-168, 0, 10), forearm_R=(-20, 0, 0), upperarm_L=(10, 0, -14),
            thigh_L=(-20, 0, 0), shin_L=(10, 0, 0), thigh_R=(30, 0, 0), shin_R=(20, 0, 0),
            cape=(16, 0, 0))
move("haul", 72000, [
    (STAND, CLOSED), (LASH_CRACK, ARMS), (HAUL, ARMS), (FIST_UP, ARMS), (SLAM_FIST, ARMS),
    (K.SETTLE, OPEN), (READY, ARMS), (STAND, CLOSED),
])

C_RAISE = lean(root=("loc", 0, 0, 0.2), pivot=(-4, 0, 0), spine=(-6, 0, 0),
               upperarm_R=(-150, 0, 20), forearm_R=(-20, 0, 0), upperarm_L=(10, 0, -10))
C_CUT = lean(root=("loc", 0, 0, -0.4), pivot=(14, 0, 0), neck=(-6, 0, 0),
             upperarm_R=(-40, 0, 10), forearm_R=(0, 0, 0), upperarm_L=(20, 0, -10),
             thigh_L=(-20, 0, 0), shin_L=(14, 0, 0), cape=(-16, 0, 0))
C_BACK = lean(root=("loc", 0, 0, -0.2), pivot=(8, 0, 0), upperarm_R=(-110, 0, -30),
              forearm_R=(-30, 0, 0), cape=(-10, 0, 0))
HURL_POINT = dict(POINT, root=("loc", 0, 0, -0.6), pivot=(22, 0, 0), thigh_L=(-30, 0, 0),
                  shin_L=(20, 0, 0), cape=(-26, 0, 0), cape_low=(-12, 0, 0))
move("conduct", 73000, [
    (STAND, CLOSED), (C_RAISE, ARMS), (C_CUT, ARMS), (C_BACK, ARMS), (READY, ARMS),
    (LIFTUP, ARMS), (HURL_POINT, ARMS), (STAND, CLOSED),
])

# the drain's level 3 finishers (vampire-drain-rest, three ideas on one strip): out of the hover
# a the grip (arms thrown wide, both fists snapped in and wrung), b the chalice (reached for,
# drunk head back, the coat blown open), c the red rain (both palms raised, then thrown down)
GRIP_WIDE = dict(HOVER, root=("loc", 0, 0, 3.2), pivot=(-6, 0, 0), spine=(-10, 0, 0),
                 upperarm_R=(-96, 0, 60), upperarm_L=(-84, 0, -60), cape=(-66, 0, 0),
                 cape_low=(-44, 0, 0), drape=("scale", 1.24))
GRIP_SHUT = lean(root=("loc", 0, 0, 1.4), pivot=(22, 0, 0), spine=(10, 0, 0), neck=(-14, 0, 0),
                 upperarm_R=(-64, 0, -14), forearm_R=(-74, 0, 0), upperarm_L=(-54, 0, 14),
                 forearm_L=(-80, 0, 0), thigh_L=(-34, 0, 0), shin_L=(44, 0, 0),
                 thigh_R=(-14, 0, 0), shin_R=(34, 0, 0), cape=(-14, 0, 0), cape_low=(-8, 0, 0))
GRIP_WRUNG = dict(GRIP_SHUT, root=("loc", 0, 0, 1.0), pivot=(26, 0, 0), forearm_R=(-88, 0, 0),
                  forearm_L=(-94, 0, 0), cape=(-20, 0, 0))
CUP_TAKE = dict(HOVER, root=("loc", 0, 0, 2.0), pivot=(6, 0, 0), upperarm_R=(-84, 0, 0),
                forearm_R=(-40, 0, 0), upperarm_L=(-10, 0, -20), forearm_L=(-20, 0, 0),
                cape=(-36, 0, 0), cape_low=(-22, 0, 0))
CUP_DRINK = lean(root=("loc", 0, 0, 1.8), pivot=(-12, 0, 0), spine=(-12, 0, 0),
                 neck=(24, 0, 0), upperarm_R=(-112, 0, 0), forearm_R=(-88, 0, 0),
                 upperarm_L=(14, 0, -30), forearm_L=(-16, 0, 0), thigh_L=(-8, 0, 0),
                 shin_L=(20, 0, 0), shin_R=(14, 0, 0), cape=(-10, 0, 0), cape_low=(-6, 0, 0))
BLOOM = lean(root=("loc", 0, 0, 3.0), pivot=(-10, 0, 0), spine=(-16, 0, 0), neck=(16, 0, 0),
             upperarm_R=(-70, 0, 84), forearm_R=(0, 0, 0), upperarm_L=(-60, 0, -84),
             forearm_L=(0, 0, 0), thigh_L=(-10, 0, -8), shin_L=(24, 0, 0), thigh_R=(4, 0, 8),
             shin_R=(18, 0, 0), cape=(-60, 0, 0), cape_low=(-44, 0, 0), drape=("scale", 1.26))
RAIN_LIFT = lean(root=("loc", 0, 0, 2.6), pivot=(4, 0, 0), spine=(-6, 0, 0), neck=(4, 0, 0),
                 upperarm_R=(-136, 0, 6), forearm_R=(0, 0, 0), upperarm_L=(-122, 0, -6),
                 forearm_L=(0, 0, 0), thigh_L=(-6, 0, 0), shin_L=(16, 0, 0), shin_R=(12, 0, 0),
                 cape=(-12, 0, 0), cape_low=(-8, 0, 0), drape=("scale", 1.06))
RAIN_LIFT_B = dict(RAIN_LIFT, root=("loc", 0, 0, 3.2), upperarm_R=(-142, 0, 8),
                   upperarm_L=(-128, 0, -8), cape=(-18, 0, 0))
RAIN_DOWN = lean(root=("loc", 0, 0, 0.6), pivot=(26, 0, 0), spine=(8, 0, 0), neck=(-16, 0, 0),
                 upperarm_R=(-64, 0, 6), forearm_R=(0, 0, 0), upperarm_L=(-50, 0, -6),
                 forearm_L=(0, 0, 0), thigh_L=(-22, 0, 0), shin_L=(18, 0, 0), thigh_R=(8, 0, 0),
                 shin_R=(12, 0, 0), cape=(-4, 0, 0), cape_low=(-2, 0, 0))
move("drain3", 74000, [
    (STAND, CLOSED), (HOVER_RISE, OPEN), (HOVER, OPEN), (HOVER_B, OPEN), (GRIP_WIDE, OPEN),
    (GRIP_SHUT, OPEN), (GRIP_WRUNG, OPEN), (CUP_TAKE, OPEN), (CUP_DRINK, OPEN), (BLOOM, OPEN),
    (RAIN_LIFT, OPEN), (RAIN_LIFT_B, OPEN), (RAIN_DOWN, OPEN), (K.SETTLE, OPEN), (STAND, CLOSED),
])
