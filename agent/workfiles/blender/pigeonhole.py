# the pigeonhole (kb/enemy-concepts.txt 3.2, direction c): an old mail sorter that catches
# what is thrown at it and files it, six slots, each slot's lamp lit sand when full; full, it
# rolls off to its post box. lazy tongs on its top corners (brass scissor arms, rust vanished
# on the wine wood; 6 px folded, 30 out) reach and grab: their bars cross across the arm, so
# the zigzag shows from the front once an arm lifts; a hooded lamp on top tells its mood
# (warm, hot, dark); at night it is shut (its shutter down, the lamp dark). about 32x32 on
# three navy wheels, exported in a 64x48
# cell (the tongs reach past). PIGEON=a|b picks a look concept. the thrown thing is the game's
# own sprite, drawn by code at the grip marks. units are art px, z up, facing -y.

import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from shapes import PARTS, add, disc, part, plate, rod

LOOKS = {
    # a: a sorting case, a tall wine cabinet with its 3x2 grid of slots in the front under a
    # roll shutter, a drawer below, the hooded lamp on top, the tongs on its top corners
    "a": "case",
    # b: a carousel, a round wine drum of six slots round its waist that turns to bring an
    # empty slot to the front as it files, the lamp on a bent stalk over its lid
    "b": "carousel",
}
LOOK = LOOKS[os.environ.get("PIGEON", "b")]

CELL = (64, 48)
GROUND = (32.0, 44.0)
TILT = 0.3

BONES = [("root", None, (0, 0, 0), (0, 0, 1)), ("body", "root", (0, 0, 3), (0, 0, 4))]
SLOTS = 6
LAMPS = ("lamp", "lamp_hot", "lamp_off", "lamp_snow")
# the tongs per state: arm length (px) of five crossed pairs of bars
REACH = {"fold": 6.0, "half": 16.0, "out": 30.0}
PAIRS = 5
BAR = 6.6
TONG_ROOT = {"case": (8.4, -3.6, 19.6), "carousel": (6.8, -2.6, 18.6)}[LOOK]


def wheel(name, at, r=1.7):
    BONES.append((name, "root", at, add(at, (1, 0, 0))))
    disc(name, name, at, r, 0.55, "joint")
    disc(f"{name}.hub", name, add(at, (0.6 if at[0] >= 0 else -0.6, 0, 0)), 0.6, 0.1, "rust")


def lamps(bone, at, size):
    for lamp in LAMPS:
        part(lamp, bone, "sphere", size, at, lamp)


# one arm of lazy tongs on its bone from `root` along -y: crossed pairs whose bars span x (a
# zigzag seen from the front when the arm lifts) and a two jaw gripper, one part set per
# reach state; a tip bone per state
def tongs(side, root):
    BONES.append((f"arm.{side}", "body", root, add(root, (0, -1, 0))))
    x0, y0, z0 = root
    part(f"shoulder.{side}", f"arm.{side}", "sphere", (1.1, 1.1, 1.1), root, "joint")
    for state, length in REACH.items():
        dy = length / PAIRS
        h = math.sqrt(max(BAR * BAR - dy * dy, 1.0)) / 2
        for k in range(PAIRS):
            a, b = y0 - k * dy, y0 - (k + 1) * dy
            rod(f"tong.{side}.{state}.{k}u", f"arm.{side}", (x0 + h, a, z0), (x0 - h, b, z0),
                0.4, "plate")
            rod(f"tong.{side}.{state}.{k}d", f"arm.{side}", (x0 - h, a, z0), (x0 + h, b, z0),
                0.4, "plate")
        tip = (x0, y0 - length, z0)
        for j, s in (("l", 1), ("r", -1)):
            rod(f"tong.{side}.{state}.jaw{j}", f"arm.{side}", add(tip, (s * h, 0, 0)),
                add(tip, (s * 0.5, -2.0, 0)), 0.5, "joint", "cone")
        BONES.append((f"tip.{side}.{state}", f"arm.{side}", add(tip, (0, -1.2, 0)),
                      add(tip, (0, -2.2, 0))))


def case():
    for name, at in (("wheel.f", (0, -3.0, 1.8)), ("wheel.L", (6.4, 3.2, 1.8)),
                     ("wheel.R", (-6.4, 3.2, 1.8))):
        wheel(name, at, 1.8)
    part("chassis", "body", "box", (7.4, 4.6, 0.5), (0, 0.2, 3.4), "joint")
    body = (0, 0.8, 12.0)
    part("cabinet", "body", "box", (8.0, 5.0, 10.0), (0, 0, 13.8), "sorter_wood", shade=body)
    part("cornice", "body", "box", (8.6, 5.5, 0.6), (0, 0, 24.2), "sorter_wood", shade=body)
    part("drawer", "body", "box", (6.0, 0.15, 2.6), (0, -5.05, 7.6), "sorter_wood", shade=body)
    part("handle", "body", "box", (1.3, 0.35, 0.4), (0, -5.3, 8.1), "rust")
    # the grid: a rust frame of pigeonholes over their dark backs, a sand lamp low in each
    # full one; it fills the bottom row first
    part("backs", "body", "box", (7.2, 0.12, 5.6), (0, -5.05, 17.6), "sorter_hole")
    for k, x in enumerate((-7.0, -2.35, 2.35, 7.0)):
        part(f"post{k}", "body", "box", (0.5, 0.3, 5.9), (x, -5.3, 17.6), "rust")
    for k, z in enumerate((12.0, 17.6, 23.2)):
        part(f"shelf{k}", "body", "box", (7.5, 0.3, 0.5), (0, -5.3, z), "rust")
    for i in range(SLOTS):
        x, z = (-4.7, 0.0, 4.7)[i % 3], (14.8, 20.4)[i // 3]
        part(f"full{i}", "body", "box", (1.0, 0.2, 0.75), (x, -5.2, z - 1.3), "sorter_lamp")
        BONES.append((f"slot{i}", "body", (x, -5.4, z), (x, -6.4, z)))
    # the sides: a rust label holder and a brass grip, so a side reads as a cabinet's
    for side, sx in (("L", 1), ("R", -1)):
        part(f"label.{side}", "body", "box", (0.12, 2.0, 1.3), (8.05 * sx, 0.4, 12.0), "rust")
        part(f"grip.{side}", "body", "box", (0.35, 1.6, 0.45), (8.2 * sx, 0.4, 16.4), "plate")
    # the roll shutter: its drum over the grid, the slats it lets down at night
    disc("roll", "body", (0, -5.5, 23.9), 0.9, 7.6, "sorter_shutter")
    for k in range(6):
        part(f"slat{k}", "body", "box", (7.6, 0.15, 0.9), (0, -5.7, 22.4 - 1.9 * k),
             "sorter_shutter")
    # the hooded lamp on a stalk on top
    BONES.append(("eye", "body", (0, 0.6, 24.8), (0, -0.4, 27.6)))
    rod("stalk", "eye", (0, 0.6, 24.8), (0, -0.4, 27.4), 0.6, "joint")
    part("hood", "eye", "sphere", (1.9, 1.8, 1.1), (0, -0.8, 28.1), "rust",
         shade=(0, -0.6, 26.6))
    lamps("eye", (0, -2.0, 27.5), (1.2, 0.7, 1.0))


def carousel():
    for k, name in enumerate(("wheel.f", "wheel.L", "wheel.R")):
        a = math.radians(-90 + 120 * k)
        wheel(name, (4.6 * math.cos(a), 4.6 * math.sin(a), 1.6), 1.6)
    part("base", "body", "cylinder", (5.6, 5.6, 0.7), (0, 0, 3.6), "rust",
         shade=(0, 0, 2.0))
    part("post", "body", "cylinder", (1.4, 1.4, 1.4), (0, 0, 5.6), "joint")
    BONES.append(("drum", "body", (0, 0, 7.0), (0, 0, 8.0)))
    sh = (0, 0.6, 13.0)
    part("drum", "drum", "cylinder", (7.0, 7.0, 6.4), (0, 0, 13.6), "sorter_wood", shade=sh)
    for name, z in (("hoop.b", 7.6), ("hoop.t", 19.6)):
        part(name, "drum", "cylinder", (7.3, 7.3, 0.45), (0, 0, z), "rust", shade=sh)
    part("lid", "drum", "cylinder", (6.4, 6.4, 0.4), (0, 0, 20.4), "sorter_wood", shade=sh)
    # six slots round the waist, a sand lamp low in each full one; the night shutter a band
    # of ink slats round them
    for i in range(SLOTS):
        a = math.radians(-90 + 60 * i)
        out = (math.cos(a), math.sin(a), 0)
        tan = (-math.sin(a), math.cos(a), 0)
        c = (7.05 * out[0], 7.05 * out[1], 14.2)
        plate(f"slot{i}", "drum", c, tan, (0, 0, 1), 1.5, 2.3, "sorter_hole", 0.12)
        lip = (7.15 * out[0], 7.15 * out[1], 16.8)
        plate(f"lip{i}", "drum", lip, tan, (0, 0, 1), 1.9, 0.4, "rust", 0.14)
        BONES.append((f"slot{i}", "drum", c, add(c, out)))
        lamp_at = (7.2 * out[0], 7.2 * out[1], 11.4)
        part(f"full{i}", "drum", "box", (0.9, 0.9, 0.6), lamp_at, "sorter_lamp",
             (0, 0, math.degrees(a)))
    for k in range(5):
        part(f"slat{k}", "drum", "cylinder", (7.25, 7.25, 0.6), (0, 0, 16.8 - 1.4 * k),
             "sorter_shutter", shade=sh)
    # the lamp on a bent stalk from the lid's back, leaning over the front
    BONES.append(("eye", "body", (0, 3.4, 20.8), (0, -1.6, 26.0)))
    rod("stalk", "eye", (0, 4.0, 20.6), (0, 3.2, 25.2), 0.6, "joint")
    rod("stalk2", "eye", (0, 3.2, 25.2), (0, -0.8, 26.4), 0.6, "joint")
    part("hood", "eye", "sphere", (1.9, 1.8, 1.1), (0, -1.4, 26.9), "rust",
         shade=(0, -1.2, 25.4))
    lamps("eye", (0, -2.5, 26.2), (1.2, 0.7, 1.0))


(case if LOOK == "case" else carousel)()
for side, sx in (("L", 1), ("R", -1)):
    tongs(side, (TONG_ROOT[0] * sx, TONG_ROOT[1], TONG_ROOT[2]))

ALL = [p[0] for p in PARTS]


# the parts a frame hides: the tongs of other reach states, the empty slots' lamps, the
# shutter by day, the lamps of other moods
def hidden(state="fold", full=0, shut=False, lamp="lamp"):
    hide = [n for n in ALL if n.startswith("tong.") and n.split(".")[2] != state]
    hide += [f"full{i}" for i in range(full, SLOTS)]
    if not shut:
        hide += [n for n in ALL if n.startswith("slat")]
    hide += [n for n in LAMPS if n != lamp]
    return hide


REST = {b: (0, 0, 0) for b, *_ in BONES}
REST["root"] = REST["body"] = ("loc", 0, 0, 0)


def pose(**bones):
    p = dict(REST)
    for k, v in bones.items():
        if k == "drum" and LOOK != "carousel":
            continue
        p[k.replace("_", ".")] = v
    return p


# both arms: lift (deg, + up), turn (deg, + out from the middle)
def arms(lift, turn, **rest):
    return pose(arm_L=(lift, 0, turn), arm_R=(lift, 0, -turn), **rest)


ROLL, CATCH, SPREAD, SHUT, JAM, FILE = 0, 100, 200, 300, 400, 500
# the catch lift; the turn that brings both tips together over the middle at full reach
LIFT = 55
MEET = -math.degrees(math.atan2(TONG_ROOT[0], REACH["out"] * math.cos(math.radians(LIFT))))
HANG = -35


# rolling: the wheels turn, the cabinet rocks a little on them, the folded tongs hang
def roll(i):
    spin = (0, 90 * i, 0)
    return arms(HANG, 4, body=("loc", 0, 0, 0.3 * (i % 2)), wheel_f=spin, wheel_L=spin,
                wheel_R=spin, eye=(0, 2 if i % 2 else -2, 0), drum=(0, -120, 0))


# the catch with two slots full: the tongs reach up, tips together on the thing (0), the jaws
# bite and the drum bobs up (1); the filing: draw it in (0) and down to the next free slot (1),
# the lamp bows and the drum dips to push it home (2); filed (3, 4): the third slot lit, the
# carousel turns the next empty slot to the front while the tongs settle
def catch(i):
    return arms(LIFT, (MEET, MEET * 0.9)[i], eye=(0, (0, 4)[i], 0),
                body=("loc", 0, 0, 0.5 * i), drum=(0, -120, 0))


def filing(i):
    lift = (50, 0, -10, HANG + 12, HANG)[i]
    turn = (MEET * 1.6, -6, -2, 8, 4)[i]
    eye = (6, 10, 18, -6, 0)[i]
    spin = -120 - (0, 0, 0, 30, 60)[i]
    sink = (0.4, -0.3, -0.7, 0.5, 0)[i]
    return arms(lift, turn, eye=(eye, 0, 0), drum=(0, spin, 0), body=("loc", 0, 0, sink))


ACTIONS = {
    "roll": [(ROLL + 8 * i, roll(i)) for i in range(5)],
    "catch": [(CATCH + 6 * i, catch(i)) for i in range(2)],
    "file": [(FILE + 8 * i, filing(i)) for i in range(5)],
    # the post's wind up: both arms swing wide into a V, the lamp up and snow (roll only)
    "spread": [(SPREAD, arms(42, 40, eye=(-10, 0, 0), drum=(0, -120, 0)))],
    # jammed on a thing too big to file: the tongs half out and crossed askew, the drum
    # wrenched off its turn, the lamp dark and bowed
    "jam": [(JAM, pose(arm_L=(20, 0, -18), arm_R=(-8, 0, 30), eye=(18, 0, 6),
                       drum=(0, -138, 0), body=("loc", 0, 0, -0.3)))],
    "shut": [(SHUT, arms(HANG - 20, 0, body=("loc", 0, 0, -0.4), eye=(30, 0, 0),
                         drum=(0, -120, 0)))],
}

FACINGS = ("down", "up", "right")
FILE_STATES = ("half", "fold", "fold", "fold", "fold")
SHOTS = [("pigeon_shut", "shut", "down", [SHUT], hidden(shut=True, lamp="lamp_off"))]
for f in FACINGS:
    SHOTS.append((f"pigeon_roll_{f}", "roll", f, [ROLL + 8 * i for i in range(4)],
                  hidden(full=2)))
    SHOTS.append((f"pigeon_spread_{f}", "spread", f, [SPREAD],
                  hidden(state="out", full=2, lamp="lamp_snow")))
    SHOTS.append((f"pigeon_jam_{f}", "jam", f, [JAM], hidden(state="half", full=2,
                                                            lamp="lamp_off")))
    SHOTS.append((f"pigeon_catch_{f}", "catch", f, [CATCH, CATCH + 6],
                  hidden(state="out", full=2)))
    SHOTS.append((f"pigeon_file_{f}", "file", f, [FILE + 8 * i for i in range(5)],
                  [hidden(state=s, full=2 if i < 3 else 3) for i, s in enumerate(FILE_STATES)]))
MARKS = {f"{s}.{side}": f"tip.{side}.{s}" for s in REACH for side in ("L", "R")}
MARKS.update({f"slot{i}": f"slot{i}" for i in range(SLOTS)})
