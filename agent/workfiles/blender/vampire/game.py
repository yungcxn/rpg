# the vampire's in-game shots on vampire/kits.py's rig (look h, the red collar): idle, walk and
# the flare per facing (vampire/rig.py's poses), the hunch facing down for the change, in the
# look KITS_VLOOK names (cold: the unlit noble, dusk: the violet layer the night dithers over
# it). export:
#   KITS_VLOOK=cold blender -b --factory-startup -P agent/workfiles/blender/export.py --
#   agent/workfiles/blender/vampire/game.py <scratch>/vampire_cold.tri

import importlib.util
import os

_here = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("kits_vampire",
                                               os.path.join(_here, "kits.py"))
K = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(K)
V = K.V

CELL, GROUND, TILT, BONES, PARTS = K.CELL, K.GROUND, K.TILT, K.BONES, K.PARTS
MARKS = {"face": "face", "hand": "hand.R", "hand_l": "hand.L"}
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
