# the vampire's in-game shots on vampire/kits.py's rig (look h, the red collar): idle, walk and
# the flare per facing (vampire/rig.py's poses), the hunch facing down for the change, in the
# look KITS_VLOOK names (cold: the unlit noble, dusk: the violet layer the night dithers over
# it). export:
#   KITS_VLOOK=cold blender -b --factory-startup -P agent/workfiles/blender/export.py --
#   agent/workfiles/blender/vampire/game.py <scratch>/vampire_cold.tri

import importlib.util
import os
import re

_here = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("kits_vampire",
                                               os.path.join(_here, "kits.py"))
K = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(K)
V = K.V

CELL, GROUND, TILT, BONES, PARTS = K.CELL, K.GROUND, K.TILT, K.BONES, K.PARTS
MARKS = {"face": "face", "neck": "neck", "hand": "hand.R", "hand_l": "hand.L"}
if V.LEVEL:
    MARKS.update(hips="hips", cape="cape", mid="cape_low", hem="hem", foot="foot.R", foot_l="foot.L")
ACTIONS = dict(K.ACTIONS)

SHOTS = list(V.SHOTS)
SHOTS.append(("vamp_hunch_down", "sig", "down", [V.SIG], V.HIDDEN + V.WINGS))

# the change in as picked (C flash flare, slowed): curled under the coat, curled deeper, risen
# with the arms half out, the flare thrown wide, its billow at the top, settling, standing; the
# flash shots are the white silhouettes of the deep curl, the rise and the flare
CHANGE, HURT, STEP = 3000, 3500, 6
CURL = dict(K.HUNCH, root=("loc", 0, 0, -0.4), spine=(8, 0, 0), neck=(-4, 0, 0), cape=(6, 0, 0))
DEEP = dict(K.HUNCH, root=("loc", 0, 0, -1.3), spine=(22, 0, 0), neck=(-12, 0, 0),
            upperarm_L=(-40, 0, -12), upperarm_R=(-40, 0, 12), forearm_L=(-80, 0, 0),
            forearm_R=(-80, 0, 0), cape=(18, 0, 0))
RISEN = K.D(root=("loc", 0, 0, 0.9), spine=(-2, 0, 0), neck=(-4, 0, 0),
            upperarm_L=(0, 0, -50), upperarm_R=(0, 0, 50), forearm_L=(0, 0, -40),
            forearm_R=(0, 0, 40), cape=(-12, 0, 0), drape=("scale", 1.04))
BILLOW = dict(K.FLARE, root=("loc", 0, 0, 2.6), spine=(-11, 0, 0), upperarm_L=(0, 0, -104),
              upperarm_R=(0, 0, 104), cape=(-34, 0, 0), drape=("scale", 1.12))
CHANGE_POSES = [CURL, DEEP, RISEN, K.FLARE, BILLOW, K.SETTLE, K.STAND]
WINGED = [False, False, True, True, True, True, False]
ACTIONS["change"] = [(CHANGE + STEP * i, V.pose(**p)) for i, p in enumerate(CHANGE_POSES)]
change_ticks = [CHANGE + STEP * i for i in range(len(CHANGE_POSES))]
SHOTS.append(("vamp_change_down", "change", "down", change_ticks,
              [[] if w else V.HIDDEN + V.WINGS for w in WINGED]))
SHOTS.append(("vamp_change_flash_down", "change", "down", change_ticks[1:4],
              [V.HIDDEN + V.WINGS, [], []]))

# struck: thrown back off the heels, the head snapped up, the coat lagging forward
RECOIL = K.D(root=("loc", 0, 0, -0.3), spine=(-12, 0, 0), neck=(10, 0, 0), cape=(14, 0, 0),
             cape_low=(8, 0, 0))
ACTIONS["hurt"] = [(HURT, V.pose(**RECOIL)), (HURT + STEP, V.pose(**RECOIL))]
for f in ("down", "up", "right"):
    back = V.BACK if f == "up" else []
    SHOTS.append((f"vamp_hurt_{f}", "hurt", f, [HURT], V.HIDDEN + V.WINGS + back))

# Slash&Drink's rake chain (the light taps, sets.py's final mockup poses): per rake the wind,
# the cut, the follow and the ready stance it ends on; right hand, left hand, then both down
_spec_sets = importlib.util.spec_from_file_location("sets_vampire",
                                                    os.path.join(_here, "sets.py"))
S = importlib.util.module_from_spec(_spec_sets)
_spec_sets.loader.exec_module(S)
RAKE = 4000
RAKES = {
    "rake1": [S.R1_WIND, S.R1_CUT, S.R1_FOLLOW, S.READY],
    "rake2": [S.R2_WIND, S.R2_CUT, S.R2_FOLLOW, S.READY],
    "rake3": [S.R3_WIND, S.R3_CUT, S.R3_HOLD, S.READY],
}
for i, (name, poses) in enumerate(RAKES.items()):
    base = RAKE + 100 * i
    ACTIONS[name] = [(base + STEP * k, V.pose(**p)) for k, p in enumerate(poses)]
    open_coat = name == "rake3"
    hidden = [[] if open_coat and k < 3 else V.WINGS for k in range(len(poses))]
    for f in ("down", "up", "right"):
        back = V.BACK if f == "up" else []
        SHOTS.append((f"vamp_{name}_{f}", name, f, [base + STEP * k for k in range(len(poses))],
                      [h + back for h in hidden]))

# Slash&Drink's bite (the heavy, sets.py's leap and cling): the coil, the leap, the two bites
# clinging on (chewed in turn), the kick off the shell, the crouch it lands in
BITE = 4400
BITE_POSES = [K.COIL, S.LEAP, S.CLING_BITE, S.CLING_BITE2, S.KICK, S.CROUCH]
ACTIONS["bite"] = [(BITE + STEP * k, V.pose(**p)) for k, p in enumerate(BITE_POSES)]
for f in ("down", "up", "right"):
    back = V.BACK if f == "up" else []
    SHOTS.append((f"vamp_bite_{f}", "bite", f, [BITE + STEP * k for k in range(len(BITE_POSES))],
                  V.WINGS + back))

# Slash&Drink's drain (the heavy hold, sets.py's drain and drain2): the rise, the palm out and its
# pulse, the settle; level 2 lifted off the ground, both arms thrown wide, the cape spread; level
# 3's grip: the arms thrown wider, both fists snapped shut and wrung, the settle
DRAIN = 4600
DRAINS = {
    "drain": [K.RISE, K.PALM, K.PALM_B, K.SETTLE],
    "drain2": [S.HOVER_RISE, S.HOVER, S.HOVER_B, K.SETTLE],
    "grip": [S.GRIP_WIDE, S.GRIP_SHUT, S.GRIP_WRUNG, K.SETTLE],
}
for i, (name, poses) in enumerate(DRAINS.items()):
    base = DRAIN + 100 * i
    ACTIONS[name] = [(base + STEP * k, V.pose(**p)) for k, p in enumerate(poses)]
    for f in ("down", "up", "right"):
        # from behind the open coat's wings seam over the back: hidden there; lifted (level 2)
        # the mantle seams under the collar: hidden too, the cloak covers its place
        lifted = ["mantle"] if name != "drain" else []
        back = V.BACK + V.WINGS + lifted if f == "up" else []
        SHOTS.append((f"vamp_{name}_{f}", name, f, [base + STEP * k for k in range(len(poses))],
                      back))

# the other four weapon sets' moves, a strip each in play order: sets.py's own poses and hidden
# parts by their move and frame there, the frames the final mockup strips show
# (agent/tool/px/form/vampire_sets/); standing is the look's idle; the coat wings, the beast and
# the crescent are drawn by code
SETS = 5000
SET_FRAMES = {
    "flick": [("flick", k) for k in (1, 2, 3, 4)],
    "cloud": [("cloud", k) for k in (1, 2, 3, 4, 6, 7)],
    "ward": [("ward", k) for k in (1, 2, 3)] + [("rush", k) for k in (1, 2, 3, 4)],
    "lash": [("lash", k) for k in (1, 2, 3, 7)],
    "haul": [("haul", k) for k in (6, 1, 2, 3, 4, 5)],
    "tear": [("tear", k) for k in (1, 2, 3, 4, 5, 6, 7, 8)],
    "reel": [("reel", k) for k in (1, 2, 3, 4, 5)],
    "jaws": [("point", k) for k in (1, 2, 4)],
    "jaws_hold": [("kneel", k) for k in (1, 2, 3)],
    "wings": [("wingshot", k) for k in (1, 2, 11, 12, 13, 3, 14, 20, 4, 5, 6, 7, 15, 16, 17, 18, 19,
                                        8, 9)],
    "sword": [("conduct", k) for k in (1, 2, 3, 6, 4)],
    "whirl": [("magic", k) for k in (4, 5, 9, 8, 11)],
}


# an arm by its two joints: forward swing and sideways lift (90 out to the side, 180 overhead)
def arm(swing, lift, bend=0, turn=0):
    return {"upperarm.R": (swing, 0, lift), "forearm.R": (bend, 0, turn)}


def arms(swing, lift, bend=0, turn=0):
    left = {"upperarm.L": (swing, 0, -lift), "forearm.L": (bend, 0, -turn)}
    return dict(arm(swing, lift, bend, turn), **left)


# an arm driven straight ahead vanishes in front of the body (facing down) or behind it (facing
# up): there it goes ahead and out to the side, low facing down, high facing up, so the hand
# clears the coat (facing up the other hand stays under it, a lone px at the hem reads as dirt);
# by the frame's place in its strip
TUCKED = {"upperarm.L": (0, 0, 0), "forearm.L": (0, 0, 0)}
COCKED = arm(0, 85, 0, 70)
OUT = arm(0, 70, 0, 25)
LOW = {"down": arm(-10, 52), "up": dict(arm(-10, 48), **TUCKED)}
AHEAD = {"down": arm(-20, 64), "up": dict(arm(-20, 108), **TUCKED)}
BOTH_AHEAD = {"down": arms(-20, 62), "up": arms(-20, 112)}
COLLAR = {14: arm(0, 84, 0, 80), 15: arm(0, 62, 0, 100)}
SET_TWEAKS = {
    ("flick", "down"): {0: COCKED, 1: AHEAD["down"], 2: OUT},
    ("flick", "up"): {0: COCKED, 1: AHEAD["up"], 2: OUT},
    ("cloud", "down"): {2: BOTH_AHEAD["down"], 3: arms(-10, 75, 0, 25)},
    ("cloud", "up"): {2: arms(-10, 112), 3: arms(-10, 75, 0, 25)},
    ("ward", "down"): {1: arms(-25, 78), 2: arms(-10, 92, 0, 20), 4: {"root": ("loc", 0, 0, 1.6)}},
    ("ward", "up"): {1: arms(-10, 72, 0, 20), 2: arms(-10, 92, 0, 20)},
    ("lash", "down"): {0: COCKED, 1: AHEAD["down"], 2: LOW["down"]},
    ("lash", "up"): {0: arm(0, 81, 0, 70), 1: AHEAD["up"], 2: dict(arm(-10, 52), **TUCKED)},
    ("haul", "down"): {1: AHEAD["down"], 2: arm(0, 118), 3: arm(0, 136), 4: arm(-40, -20)},
    ("haul", "up"): {1: AHEAD["up"], 2: arm(0, 118), 3: arm(0, 136),
                     4: dict(arm(0, 66, 0, 25), pivot=(18, 0, 0), spine=(6, 0, 0), **TUCKED)},
    ("tear", "down"): {0: arms(-45, 30, -20, -80), 1: arms(10, 70, -90), 2: arms(20, 80, -100),
                       3: arms(-50, 25), 4: arms(20, 85, -100), 5: arms(0, 130),
                       6: arms(0, 60)},
    ("lash", "right"): {2: arm(-62, 0)},
    ("haul", "right"): {2: arm(-94, 0, -26), 3: arm(-108, 0, -14), 4: arm(-92, 0)},
    ("tear", "right"): {5: arms(-48, 6, -30), 6: arms(-55, 6, -30)},
    ("tear", "up"): {0: BOTH_AHEAD["up"], 1: arms(0, 85, 0, 60),
                     2: dict(arms(20, 80, 0, 75), pivot=(-20, 0, 0), spine=(-12, 0, 0)),
                     3: BOTH_AHEAD["up"], 4: arms(10, 80, 0, 80), 5: arms(0, 135),
                     6: arms(0, 65)},
    ("reel", "down"): {1: arm(0, 135), 2: arm(0, 112), 3: OUT, 4: LOW["down"]},
    ("reel", "up"): {1: arm(0, 135), 2: arm(0, 112), 3: OUT, 4: LOW["up"]},
    ("jaws", "down"): {0: COCKED, 1: AHEAD["down"]},
    ("jaws", "up"): {0: COCKED, 1: AHEAD["up"]},
    ("jaws_hold", "down"): {1: arm(-40, 40)},
    ("jaws_hold", "up"): {1: dict(LOW["up"], pivot=(14, 0, 0), spine=(6, 0, 0))},
    ("jaws_hold", "right"): {1: arm(-82, 0)},
    ("wings", "down"): {3: arms(55, 35, -30), 4: arms(20, 36, 0, 55), 6: arms(25, 28, -60),
                        9: arms(-35, 40), **COLLAR},
    ("wings", "up"): {3: {"neck": (-2, 0, 0)}, 4: arms(20, 36, 0, 55), 6: arms(25, 28, -60),
                      7: arms(35, 28, -80), 8: arms(50, 30, -40), 9: arms(-25, 45),
                      **COLLAR},
    ("wings", "right"): {3: arm(43, 39, -30), 8: arm(40, 26, -40)},
    ("sword", "down"): {0: arm(0, 132), 1: LOW["down"], 2: COCKED, 3: AHEAD["down"]},
    ("sword", "up"): {0: arm(0, 132), 1: LOW["up"], 2: COCKED,
                      3: dict(arm(-20, 112), **TUCKED)},
    ("whirl", "down"): {0: arms(0, 88, 0, 15), 1: BOTH_AHEAD["down"]},
    ("whirl", "up"): {0: arms(0, 88, 0, 15), 1: BOTH_AHEAD["up"]},
}
# facing up: the coat covers the back hair (V.BACK), the mantle seams under the collar where the
# body leaves its rest, the legs show as specks through the swung hem
LEGS = [f"{part}.{side}" for part in ("shin", "boot") for side in ("L", "R")]
SET_UP_HIDDEN = {"flick": ["mantle"], "reel": ["mantle"], "haul": LEGS, "tear": LEGS,
                 "cloud": ["mantle"] + LEGS, "ward": ["mantle"] + LEGS}
# the collar set and tugged: the hand the closed coat hides sideways shows facing down and up
RIGHT_ARM = [part for part in V.ARMS if part.endswith(".R")]
set_hidden = {shot[len("set_"):]: hidden for shot, _, _, _, hidden in S.SHOTS}
for i, (name, picks) in enumerate(SET_FRAMES.items()):
    for j, f in enumerate(("down", "up", "right")):
        base = SETS + 200 * (3 * i + j)
        ticks = [base + STEP * k for k in range(len(picks))]
        tweaks = SET_TWEAKS.get((name, f), {})
        ACTIONS[f"{name}_{f}"] = [
            (tick, dict(S.ACTIONS[move][k][1], **tweaks.get(n, {})))
            for n, (tick, (move, k)) in enumerate(zip(ticks, picks))]
        hidden = [set_hidden[move][k] for move, k in picks]
        if name == "wings" and f != "right":
            for n in COLLAR:
                hidden[n] = [part for part in hidden[n] if part not in RIGHT_ARM]
        if f == "up":
            hidden = [h if h is S.COATLESS else h + V.BACK + SET_UP_HIDDEN.get(name, [])
                      for h in hidden]
        SHOTS.append((f"vamp_{name}_{f}", f"{name}_{f}", f, ticks, hidden))

# the count's coat is wide: facing down and up Slash&Drink's hands go ahead and out too, as the other
# sets' do (by strip and facing, the frame's place in it)
if V.LEVEL:
    def left(swing, lift, bend=0, turn=0):
        return {"upperarm.L": (swing, 0, -lift), "forearm.L": (bend, 0, -turn)}

    CLAWS = {
        "rake1": {0: COCKED, 1: arm(-20, 66), 2: arm(-20, 40)},
        "rake2": {0: left(0, 85, 0, 70), 1: left(-20, 66), 2: left(-20, 40)},
        "rake3": {0: arms(0, 88, 0, 65), 1: arms(-20, 66), 2: arms(-20, 45)},
        "bite": {1: arms(-20, 84), 2: arms(-20, 56, 0, -20), 3: arms(-20, 50, 0, -20),
                 4: arms(0, 78, 0, 20)},
        "drain": {0: arm(-10, 45), 1: arm(-20, 74), 2: arm(-20, 80)},
        "drain2": {0: arms(-10, 50), 1: arms(-20, 84), 2: arms(-20, 90)},
        "grip": {0: arms(0, 96), 1: arms(-20, 66, 0, -20), 2: arms(-20, 54, 0, -30)},
    }
    # facing right the leap lies along its flight: the claws reach past the teeth, not to the ground
    LEAPT = {"bite": {1: arms(-158, 6, -8), 2: arms(-150, 6, -24), 3: arms(-150, 6, -34),
                      4: arms(-50, 14, -30)},
             "rake3": {1: arms(-100, 6), 2: arms(-84, 6, -12)}}
    for name, down in CLAWS.items():
        keys = ACTIONS[name]
        for f, base in (("down", 20000), ("up", 20100), ("right", 22000)):
            frames = down if f != "right" else LEAPT.get(name, {})
            at = base + 200 * list(CLAWS).index(name)
            ticks = [at + STEP * k for k in range(len(keys))]
            ACTIONS[f"{name}_{f}"] = [(t, dict(key[1], **frames.get(k, {})))
                                      for k, (t, key) in enumerate(zip(ticks, keys))]
            SHOTS = [(shot[0], f"{name}_{f}", f, ticks, shot[4])
                     if shot[0] == f"vamp_{name}_{f}" else shot for shot in SHOTS]

spans = sorted((min(t for t, _ in keys), max(t for t, _ in keys), name) for name, keys in ACTIONS.items())
for (_, end, one), (start, _, other) in zip(spans, spans[1:]):
    assert end < start or not V.LEVEL, f"{one} and {other} share ticks"

# VSHOTS=<regex>: only these shots, for a quick look
if os.environ.get("VSHOTS"):
    SHOTS = [s for s in SHOTS if re.search(os.environ["VSHOTS"], s[0])]
