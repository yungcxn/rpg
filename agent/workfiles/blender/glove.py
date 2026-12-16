# the glove of the hands scroll: a white glove with no arm in it, five fingers, a stiff flared
# cuff with a red band at its rim. units are art px, z up, the palm faces -y (the view) at rest,
# fingers up, the thumb on +x. the root's head is the palm's middle, so turns keep it in the
# cell. one action keys a pose library, a pose a tick; LIB lists them in shot frame order.
# export.py builds it, `px raster` puts it.

import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from shapes import PARTS, mul, part, rod

# the glove's size: its px over the model's (the model keeps hand proportions at 1)
S = float(os.environ.get("GLOVE_S", "1.5"))

# the atlas exports (GLOVE_CELL 32 or 48, at GLOVE_S 1): a square cell round the palm's middle;
# the pose library (no GLOVE_CELL) keeps the mockups' 64 cell
ATLAS_CELL = int(os.environ.get("GLOVE_CELL", "0"))
CELL = (ATLAS_CELL, ATLAS_CELL) if ATLAS_CELL else (64, 64)
GROUND = (ATLAS_CELL / 2, ATLAS_CELL / 2) if ATLAS_CELL else (32.0, 34.0)
TILT = 0.25

SNOW = "glove"
BAND = "glove_band"

# finger: base x, lengths of the two bones, radius; index next to the thumb
FINGERS = {
    "index": (1.65, 2.3, 1.8, 0.56),
    "middle": (0.55, 2.5, 2.0, 0.56),
    "ring": (-0.55, 2.3, 1.8, 0.54),
    "little": (-1.6, 1.8, 1.4, 0.5),
}
KNUCKLE_Z = 2.0

BONES = [("root", None, (0, 0, 0), (0, 0, 1))]

for name, (x, a, b, r) in FINGERS.items():
    low, base = mul((x, 0, KNUCKLE_Z - 0.6), S), mul((x, 0, KNUCKLE_Z), S)
    joint, tip, r = mul((x, 0, KNUCKLE_Z + a), S), mul((x, 0, KNUCKLE_Z + a + b), S), r * S
    BONES.append((f"{name}1", "root", base, joint))
    BONES.append((f"{name}2", f"{name}1", joint, tip))
    rod(f"{name}1", f"{name}1", low, joint, r, SNOW)
    rod(f"{name}2", f"{name}2", joint, tip, r, SNOW)
    part(f"{name}_tip", f"{name}2", "sphere", (r, r, r), tip, SNOW)

THUMB = [mul(v, S) for v in [(2.1, -0.3, -0.9), (3.3, -0.7, 0.5), (3.8, -0.9, 2.0)]]
BONES.append(("thumb1", "root", THUMB[0], THUMB[1]))
BONES.append(("thumb2", "thumb1", THUMB[1], THUMB[2]))
rod("thumb1", "thumb1", THUMB[0], THUMB[1], 0.75 * S, SNOW)
rod("thumb2", "thumb2", THUMB[1], THUMB[2], 0.7 * S, SNOW)
part("thumb_tip", "thumb2", "sphere", mul((0.7, 0.7, 0.7), S), THUMB[2], SNOW)

part("palm", "root", "sphere", mul((2.55, 1.15, 2.4), S), mul((0, 0, 0.2), S), SNOW)
part("wrist", "root", "cylinder", mul((2.0, 1.25, 0.8), S), mul((0, 0, -2.4), S), SNOW)
part("cuff", "root", "cylinder", mul((2.45, 1.6, 0.9), S), mul((0, 0, -3.8), S), SNOW)
part("band", "root", "cylinder", mul((2.75, 1.85, 0.45), S), mul((0, 0, -5.0), S), BAND)

FINGER_NAMES = list(FINGERS)


def hand(curl=None, root=(0, 0, 0), thumb=(0, 0, 0), thumb2=(0, 0, 0), spread=0, fan=None):
    # curl: finger -> 0 straight .. 1 tucked into the palm; spread fans them evenly (deg a
    # finger), fan sets a finger's own
    curl, fan = curl or {}, fan or {}
    p = {"root": root}
    for i, name in enumerate(FINGER_NAMES):
        c = curl.get(name, 0.0)
        fan_deg = fan.get(name, -spread * (1.5 - i))
        p[f"{name}1"] = (80 * c, 0, fan_deg)
        p[f"{name}2"] = (95 * c, 0, 0)
    p["thumb1"] = thumb
    p["thumb2"] = thumb2
    return p


FIST = {n: 1.0 for n in FINGER_NAMES}
TUCK = (40, 0, 35)
LIB = [
    ("open", hand(spread=12)),
    ("fist", hand(FIST, thumb=TUCK, thumb2=(30, 0, 0))),
    ("one", hand(dict(FIST, index=0), thumb=TUCK, thumb2=(30, 0, 0))),
    ("two", hand(dict(FIST, index=0, middle=0), thumb=TUCK, thumb2=(30, 0, 0),
                 fan=dict(index=-14, middle=10))),
    ("three", hand(dict(FIST, index=0, middle=0, ring=0), thumb=TUCK, thumb2=(30, 0, 0),
                   fan=dict(index=-16, middle=0, ring=16))),
    ("side", hand(root=(0, 90, 0), thumb=(0, 0, 25))),
    ("back", hand(root=(0, 180, 0), spread=12)),
    ("right", hand(root=(0, 0, -90), spread=12)),
    ("down", hand(root=(0, 180, 180), spread=12)),
    ("flick_load", hand(dict(index=0.2, middle=0.9, ring=0.2, little=0.25), thumb=(35, 0, 20),
                        thumb2=(30, 0, 0))),
    ("flick", hand(dict(index=0.2, ring=0.2, little=0.25), thumb=(10, 0, 5))),
    ("grab", hand({n: 0.55 for n in FINGER_NAMES}, thumb=(25, 0, 15))),
    ("walk_a", hand(dict(FIST, index=0, middle=0), root=(0, 180, 180), thumb=TUCK,
                    fan=dict(index=-26, middle=22))),
    ("walk_b", hand(dict(FIST, index=0.35, middle=0), root=(0, 180, 180), thumb=TUCK,
                    fan=dict(index=-8, middle=6))),
    # the slap from above: palm down, the fingers toward the view (the cuff toward it reads as a
    # red ball), then flattened on contact
    ("slap", hand(root=(50, 0, 0), spread=12)),
    ("slapped", hand(root=(70, 0, 0), spread=12)),
    # a clap's hand leaned in (the other hand mirrors it), then edge on at contact
    ("clap", hand(root=(0, -35, 20), spread=4)),
    ("clapped", hand(root=(0, -50, 10), spread=3)),
    # the flick (a Wegschnipser) seen from the thumb side, pointing left at the mob, palm down:
    # the middle finger curled under the thumb's pad, the wrist cocked up; then the finger shot
    # straight out at the mob, the wrist kicked down
    ("flick_side_load", hand(dict(index=0.55, middle=1.0, ring=0.75, little=0.8),
                             root=(0, -90, 110), thumb=(45, 0, 25), thumb2=(30, 0, 0))),
    ("flick_side", hand(dict(index=0.55, middle=0.0, ring=0.75, little=0.8),
                        root=(0, -90, 82), thumb=(5, 0, -10))),
]
# flying: the knife hand (thumb up when pointing left), turned along its heading, 22.5 deg a
# step counterclockwise from fingers up (fly4 points left, fly12 right)
LIB += [(f"fly{i}", hand(root=(0, -90, 22.5 * i), spread=3)) for i in range(16)]
# the slap (palm on the mob's flank, the glove on its right): leaned back, swung in, followed
# through; the mirror slaps a mob on the right. A negative twist turns the palm left (to the
# mob; checked by render with curled fingers: the curl points where the palm faces)
LIB += [
    ("slap_back", hand(root=(0, -35, -30), spread=4)),
    ("slap_in", hand(root=(0, -35, 25), spread=4)),
    ("slap_through", hand(root=(0, -35, 45), spread=4)),
]
# the snap: the middle's pad on the thumb's (a pinch ring, the wrist cocked back), the squeeze
# (the thumb bent under the pressing middle finger), the in between, the click (the middle
# struck into the thumb's base, the thumb sprung far out, the wrist kicked forward); the wrist's
# kick carries the read: the pinch to click silhouette changes about half (measured, 0.15
# without it)
SNAP_FINGERS = dict(index=0.5, ring=0.95, little=1.0)
LIB += [
    ("pinch", hand(dict(SNAP_FINGERS, middle=0.55), root=(0, 20, -20), thumb=(55, 0, 30),
                   thumb2=(25, 0, 0))),
    ("press", hand(dict(SNAP_FINGERS, middle=0.62), root=(0, 20, -25), thumb=(68, 0, 38),
                   thumb2=(40, 0, 0))),
    ("midsnap", hand(dict(SNAP_FINGERS, middle=0.82), root=(5, 20, 0), thumb=(5, 0, -20),
                     thumb2=(-5, 0, 0))),
    ("click", hand(dict(SNAP_FINGERS, middle=1.0), root=(10, 20, 22), thumb=(-50, 0, -70),
                   thumb2=(-25, 0, 0))),
]
TICKS = [10 * (i + 1) for i in range(len(LIB))]
ACTIONS = {"lib": [(t, p) for t, (_, p) in zip(TICKS, LIB)]}
SHOTS = [("lib", "lib", "down", TICKS, [])]

# the game's frames (agent/workfiles/art/glove/sheet32.txt and sheet48.txt, art/glove.zig in this
# order): per cell its rows of (pose, size[, squash]); a size is the px over the model, a squash
# (across, tall) scales the screen's x and its height (the swing stretched, the contact squashed)
FLY = [f"fly{i}" for i in range(16)]
ATLAS = {
    32: [
        [(p, 1.5) for p in FLY + ["open"]],
        [(p, 1.5) for p in ["back", "fist", "one", "two", "three", "slap_through", "flick_side"]]
        + [
            ("slap_back", 2), ("slap_in", 2), ("slap_in", 2, (1.4, 0.9)), ("slap_through", 2),
            ("side", 2), ("flick_side_load", 2), ("flick_side", 2), ("back", 2), ("slap", 2),
            ("slapped", 2),
        ],
    ],
    48: [[
        ("slap_in", 2.5, (0.8, 1.12)), ("back", 2.5), ("slap", 2.5), ("slapped", 2.5),
        ("back", 3), ("slap", 3), ("slapped", 3), ("clap", 3), ("clapped", 3), ("slap", 4.5),
    ]],
}
if ATLAS_CELL:
    assert S == 1, "the atlas sizes each frame itself: GLOVE_S 1"
    POSES = dict(LIB)
    ACTIONS, SHOTS, WORLD_SCALE = {"atlas": []}, [], {}
    for row_index, row in enumerate(ATLAS[ATLAS_CELL]):
        ticks = []
        for frame in row:
            pose, size, (across, tall) = frame[0], frame[1], frame[2] if len(frame) > 2 else (1, 1)
            tick = 10 * (len(WORLD_SCALE) + 1)
            ACTIONS["atlas"].append((tick, POSES[pose]))
            WORLD_SCALE[tick] = (size * across, size * tall, size * tall)
            ticks.append(tick)
        SHOTS.append((f"glove{ATLAS_CELL}_{row_index}", "atlas", "down", ticks, []))
WELD = {"palm": "hand", "wrist": "hand", "cuff": "hand"}
