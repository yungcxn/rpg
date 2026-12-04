# the werewolf's 3 scariness levels as mockups (reviews 2026-12-04-vamp-wolf and round 2,
# kb/design.txt form levels): wolf.py's rig and poses, one export per level (env KITS_LEVEL 1 2
# 3, default 1), each scarier than the last: bigger, more spikes and a crest, longer claws and
# fangs, hotter eyes, marks. env KITS_SET picks the look:
#   old   round 1 (the navy ruff sphere grows with the level: the "big block" the user saw)
#   a     no block: the ruff keeps the fur's colors and its size, growth comes from scale
#   b     a with color play: umber, ember, hellfire (fur, eyes, marks, spikes per level)
#   c     a with color play: ash blue, plum, blood black
# env KITS_FLAT=1 (round 3, the user 2026-12-05): one body for all levels, the mid level's, a bit
# smaller (scale 1.05, never grown); levels only add looks (fur, marks, eyes, veins, claws).
# env KITS_DROP (comma list: mane, bulk, ridge, crown, shoulder, horn) removes parts (finding
# the block). mockups, not final art.
# export: KITS_LEVEL=2 KITS_SET=a blender -b --factory-startup -P agent/blender/export.py --
#         agent/blender/kits_wolf.py /tmp/kits_wolf2.tri (wolf.py itself is loaded, never changed)

import importlib.util
import os

_spec = importlib.util.spec_from_file_location(
    "wolf", os.path.join(os.path.dirname(os.path.abspath(__file__)), "wolf.py"))
W = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(W)

LEVEL = int(os.environ.get("KITS_LEVEL", "1"))
SET = os.environ.get("KITS_SET", "old")
DROP = set(filter(None, os.environ.get("KITS_DROP", "").split(",")))
CELL, GROUND, TILT, BONES = W.CELL, W.GROUND, W.TILT, W.BONES
MARKS = W.MARKS
FLAT = os.environ.get("KITS_FLAT") == "1"
SCALE = 1.05 if FLAT else {"old": {1: 1.0, 2: 1.12, 3: 1.26}}.get(SET, {1: 1.0, 2: 1.16, 3: 1.34})[LEVEL]
BULK = {1: 1.0, 2: 1.1, 3: 1.2}[LEVEL] if SET == "old" else 1.0
if SET != "old":
    # the two side mane spikes point at the camera: end on they are the "block" (pink, purple)
    DROP.update(("shoulder", "mane_spike5", "mane_spike6", "vein_flank", "tall"))
if "bulk" in DROP:
    BULK = 1.0
# per level materials of every swapped slot
LOOKS = {
    "old": {1: {}, 2: {"wolf_eye": "wolf_eye2"},
            3: {"wolf_eye": "wolf_eye3", "wolf_ruff_umber": "wolf_ruff3",
                "wolf_fur_umber": "wolf_fur3"}},
    "a": {1: {"wolf_ruff_umber": "wr_a1", "wolf_tip_umber": "wt_a"},
          2: {"wolf_ruff_umber": "wr_a2", "wolf_tip_umber": "wt_a", "wolf_eye": "wolf_eye2",
              "spike": "sp_a2"},
          3: {"wolf_ruff_umber": "wr_a3", "wolf_tip_umber": "wt_a", "wolf_fur_umber": "wf_a3",
              "wolf_eye": "wolf_eye3", "spike": "sp_a3", "wolf_vein": "vn_a3"}},
    "b": {1: {"wolf_ruff_umber": "wr_a1", "wolf_tip_umber": "wt_a"},
          2: {"wolf_ruff_umber": "wf_b2", "wolf_tip_umber": "wt_a", "wolf_fur_umber": "wf_b2",
              "wolf_eye": "we_b2", "spike": "sp_b2", "wolf_scar": "sc_b2"},
          3: {"wolf_ruff_umber": "wf_b3", "wolf_tip_umber": "wt_b3", "wolf_fur_umber": "wf_b3",
              "wolf_eye": "we_b3", "spike": "sp_b3", "wolf_vein": "vn_b3", "wolf_scar": "sc_b3",
              "horn": "hn_b3",
              "bone": "bn_b3"}},
    "c": {1: {"wolf_ruff_umber": "wf_c1", "wolf_tip_umber": "wt_c", "wolf_fur_umber": "wf_c1",
              "wolf_eye": "we_c1"},
          2: {"wolf_ruff_umber": "wf_c2", "wolf_tip_umber": "wt_c2", "wolf_fur_umber": "wf_c2",
              "wolf_eye": "we_c2", "spike": "sp_c2", "wolf_scar": "sc_c2"},
          3: {"wolf_ruff_umber": "wf_c3", "wolf_tip_umber": "wt_c3", "wolf_fur_umber": "wf_c3",
              "wolf_eye": "we_c3", "spike": "sp_c3", "wolf_vein": "vn_c3", "wolf_scar": "sc_c3",
              "horn": "hn_c3",
              "bone": "bn_c3"}},
}
SWAP = LOOKS[SET][LEVEL]
CLAW = {1: 1.0, 2: 1.5, 3: 2.1}[LEVEL]
FANG = {1: 1.0, 2: 1.4, 3: 1.9}[LEVEL]
if FLAT:
    CLAW = {1: 1.0, 2: 1.2, 3: 1.5}[LEVEL]
    FANG = {1: 1.0, 2: 1.25, 3: 1.5}[LEVEL]

PARTS = []
for name, bone, shape, size, at, rot, mat, shade in W.PARTS:
    mat = SWAP.get(mat, mat)
    if name in DROP or any(name.startswith(d) for d in DROP if d != "mane"):
        continue
    if name.split(".")[0] in ("chest", "mane", "upperarm", "forearm"):
        size = tuple(s * BULK for s in size)
    if name.startswith("claw"):
        size = (size[0] * (1 + 0.3 * (LEVEL - 1)), size[1], size[2] * CLAW)
        at = (at[0], at[1], at[2] - 0.5 * (CLAW - 1))
        if LEVEL == 3:
            mat = SWAP.get("bone", "bone")
    if name.startswith("fang"):
        size = (size[0], size[1], size[2] * FANG)
    if name.startswith("eye") and LEVEL > 1:
        size = (size[0] * (1 + 0.35 * (LEVEL - 1)), size[1], size[2] * (1 + 0.5 * (LEVEL - 1)))
    PARTS.append((name, bone, shape, size, at, rot, mat, shade))


def part(name, bone, shape, size, at, mat, rot=(0, 0, 0), shade=None):
    if any(name.startswith(d) for d in DROP if d != "mane"):
        return
    mat = SWAP.get(mat, mat)
    PARTS.append((name, bone, shape, size, at, rot, mat, shade))


def pair(name, bone, shape, size, at, mat, rot=(0, 0, 0), shade=None):
    sided = any(b[0] == f"{bone}.L" for b in BONES)
    left, right = (f"{bone}.L", f"{bone}.R") if sided else (bone, bone)
    flipped = None if shade is None else (-shade[0], shade[1], shade[2])
    part(f"{name}.L", left, shape, size, at, mat, rot, shade)
    part(f"{name}.R", right, shape, size, (-at[0], at[1], at[2]), mat,
         (rot[0], -rot[1], -rot[2]), flipped)


MANE = (0, 1.0, 17.0)
if LEVEL >= 2 and "ridge" not in DROP:
    # a ridge of spikes down the back, taller mane spikes, pink slashes on the flanks
    for i, (y, z, rx) in enumerate([(2.2, 19.6, 55), (2.8, 17.6, 65), (3.0, 15.2, 75),
                                    (2.6, 13.2, 85)]):
        part(f"ridge{i}", "spine", "cone", (1.5, 1.5, 3.4), (0, y, z), "spike",
             (rx, 0, 0), MANE)
    for i, (x, y, z, rx, ry) in enumerate([(-3.4, 2.4, 21.8, 30, -30), (3.4, 2.4, 21.8, 30, 30)]):
        part(f"tall{i}", "spine", "cone", (1.7, 1.7, 3.8), (x, y, z), "spike", (rx, ry, 0),
             MANE)
if LEVEL >= 2:
    for i, (y, z) in enumerate([(-1.4, 16.8), (0.2, 16.2), (1.8, 15.6)]):
        pair(f"slash{i}", "spine", "box", (0.3, 0.55 if FLAT else 0.3, 2.8 if FLAT else 2.4),
             (5.9, y, z), "wolf_scar",
             (30, 0, 0))
if LEVEL >= 3:
    # a swept crest of horns, bone spikes on the shoulders and tail, red veins down the
    # arms and over the flank, a thicker mane crown
    pair("horn", "head", "cone", (1.0, 1.0, 3.8), (2.4, 0.6, 28.0), "horn", (55, 14, 0),
         (0, -1.2, 24.4))
    pair("shoulder_spike", "upperarm", "cone", (1.3, 1.3, 3.0), (8.0, -0.4, 17.8), "spike",
         (0, 75, 0), (0, 0, 14))
    VT = 0.5 if FLAT else 0.3
    pair("vein_arm", "forearm", "box", (0.35, VT, 2.0), (8.7, -0.8, 11.0), "wolf_vein")
    pair("vein_flank", "spine", "box", (0.35, VT, 3.0), (6.0, -0.2, 17.0), "wolf_vein",
         (-20, 0, 0))
    pair("vein_flank2", "spine", "box", (0.35, VT, 2.2), (6.0, 1.6, 15.0), "wolf_vein",
         (25, 0, 0))
    if FLAT:
        pair("vein_flank3", "spine", "box", (0.35, VT, 2.6), (6.0, 3.0, 18.0), "wolf_vein",
             (-35, 0, 0))
        pair("vein_leg", "thigh", "box", (0.35, VT, 2.4), (3.6, 0.0, -4.0), "wolf_vein")
    for i, (x, y, z, rx, ry) in enumerate([(-1.2, 3.4, 22.4, 40, -12), (1.2, 3.4, 22.4, 40, 12),
                                           (0.0, 3.8, 23.4, 30, 0)]):
        part(f"crown{i}", "spine", "cone", (1.5, 1.5, 3.4), (x, y, z), "spike", (rx, ry, 0),
             MANE)


def grown(p):
    p = dict(p)
    p["grow"] = ("scale", SCALE)
    return p


ACTIONS = {n: [(t, grown(p)) for t, p in keys] for n, keys in W.ACTIONS.items()}
SHOTS = [s for s in W.SHOTS if s[0] in ("wolf_idle_right", "wolf_claws_right",
                                         "wolf_howl_right", "wolf_lope_right")]
