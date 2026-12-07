# the kite and reel (kb/enemy-concepts.txt 3.1, direction c): a ground winch flying a kite on
# a wire. two sprites in one rig: the reel on the ground (three facings, the game mirrors right
# for left) and the kite in the air (one view: shot facing right, its nose east to the reel,
# into the west wind; its cell's ground point is its shadow, its middle KZ px over it). the
# wire and the shadow are drawn by code. calm (no wind, at night): the kite rides folded on
# the reel's back, the lamp dark. KITE=a|b picks a look concept. units are art px, z up,
# facing -y (in the kite's shots -y is east, +x away from the view). export.py builds it,
# `px raster` puts it.

import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from shapes import PARTS, add, cross, disc, mid, mul, part, plate, rod, tri, unit

LOOKS = {
    # a: a drum roller, it rolls on its drum's flanges like a beetle on its ball, two short
    # legs push from behind, the lamp on a neck out front; a box kite of two cells side on
    "a": dict(reel="drum", kite="box"),
    # b: a spool walker, a standing spool on four short legs, the lamp on a boom out front;
    # a diamond kite face on, its ribbon tail tied in bows
    "b": dict(reel="spool", kite="diamond"),
}
L = LOOKS[os.environ.get("KITE", "a")]

CELL = (48, 32)
GROUND = (24.0, 27.0)
TILT = 0.35
KZ = 13.0
# the box kite turns its side this far toward the view: the gap between its cells stays open
YAW = 0.0

BONES = [("root", None, (0, 0, 0), (0, 0, 1)), ("body", "root", (0, 0, 4), (0, 0, 5))]


def lamps(at, size):
    for lamp in ("lamp", "lamp_hot", "lamp_off"):
        part(lamp, "eye", "sphere", size, at, lamp)


def reel_drum():
    r, ax = 4.6, (0, 0, 4.6)
    BONES.extend([
        ("drum", "root", ax, add(ax, (1, 0, 0))),
        ("neck", "body", (0, 1.2, 10.0), (0, -1.6, 11.4)),
        ("eye", "neck", (0, -1.6, 11.4), (0, -2.8, 11.6)),
        ("eyelet", "eye", (0, -2.9, 10.3), (0, -2.9, 9.3)),
        ("crank", "body", (-4.6, 0, 4.6), (-5.6, 0, 4.6)),
    ])
    shade = (0, 0.4, 4.0)
    # the drum it rolls on: rust flanges with a navy hub and two bolts that show the roll,
    # the coil of wire in sky between them
    disc("reel_coil", "drum", ax, 3.7, 3.4, "reel_coil", shade)
    for k, x in enumerate((-1.4, 1.4)):
        disc(f"wound{k}", "drum", add(ax, (x, 0, 0)), 3.8, 0.3, "joint", shade)
    for side, sx in (("L", 1), ("R", -1)):
        c = add(ax, (3.75 * sx, 0, 0))
        disc(f"flange.{side}", "drum", c, r, 0.35, "rust", c)
        disc(f"hub.{side}", "drum", add(c, (0.4 * sx, 0, 0)), 1.2, 0.15, "joint")
        for k in range(2):
            a = math.radians(90 + 180 * k)
            bolt = add(c, (0.45 * sx, 0, 0), (0, 3.0 * math.cos(a), 3.0 * math.sin(a)))
            part(f"bolt.{side}{k}", "drum", "sphere", (0.3, 0.7, 0.7), bolt, "joint")
        # the yoke: an arm from each hub up to the body over the drum
        rod(f"yoke.{side}", "body", add(c, (0.5 * sx, 0, 0)), (1.7 * sx, 1.6, 9.8), 0.45,
            "joint")
        hip, knee, foot = (1.4 * sx, 3.8, 8.6), (2.0 * sx, 5.8, 5.4), (1.8 * sx, 6.6, 0.3)
        BONES.extend([
            (f"thigh.{side}", "body", hip, knee),
            (f"shin.{side}", f"thigh.{side}", knee, foot),
        ])
        rod(f"thigh.{side}", f"thigh.{side}", hip, knee, 0.6, "joint")
        rod(f"shin.{side}", f"shin.{side}", knee, foot, 0.6, "joint", "cone")
        part(f"foot.{side}", f"shin.{side}", "sphere", (0.75, 0.95, 0.45),
             add(foot, (0, -0.1, 0.1)), "joint")
    # the body riding over the drum's back, the head on a short neck out front
    part("body", "body", "sphere", (2.5, 2.6, 1.8), (0, 2.4, 9.8), "rust", (-15, 0, 0),
         (0, 2.2, 8.2))
    rod("neck", "neck", (0, 1.4, 10.0), (0, -1.4, 11.2), 0.6, "joint")
    part("head", "eye", "sphere", (1.4, 1.4, 1.2), (0, -2.0, 11.5), "joint",
         shade=(0, -1.8, 10.4))
    lamps((0, -3.2, 11.6), (1.05, 0.7, 0.95))
    part("eyelet", "eyelet", "cylinder", (0.6, 0.6, 0.22), (0, -2.9, 10.0), "metal",
         (90, 0, 0))
    rod("crank", "crank", (-4.6, 0, 4.6), (-5.0, 0, 7.1), 0.42, "rust")
    rod("knob", "crank", (-5.0, 0, 7.1), (-6.1, 0, 7.1), 0.48, "joint")


def reel_spool():
    top = 12.4
    BONES.extend([
        ("spool", "body", (0, 0.6, 5.4), (0, 0.6, top)),
        ("crank", "spool", (0, 0.6, top), (0, 0.6, top + 1)),
        ("neck", "body", (0, -2.6, 4.8), (0, -5.8, 9.6)),
        ("eye", "neck", (0, -5.8, 9.6), (0, -6.8, 10.0)),
        ("eyelet", "eye", (0, -7.2, 9.2), (0, -7.2, 8.2)),
    ])
    legs = {"fl": (2.6, -1.8), "fr": (-2.6, -1.8), "bl": (2.6, 2.8), "br": (-2.6, 2.8)}
    for leg, (x, y) in legs.items():
        sx = 1 if x > 0 else -1
        knee = (x + 1.8 * sx, y, 3.6)
        foot = (x + 1.3 * sx, y, 0.4)
        BONES.extend([
            (f"thigh.{leg}", "body", (x, y, 4.2), knee),
            (f"shin.{leg}", f"thigh.{leg}", knee, foot),
        ])
        rod(f"thigh.{leg}", f"thigh.{leg}", (x, y, 4.2), knee, 0.6, "joint")
        rod(f"shin.{leg}", f"shin.{leg}", knee, foot, 0.6, "joint", "cone")
        part(f"foot.{leg}", f"shin.{leg}", "sphere", (0.75, 0.9, 0.45), add(foot, (0, 0, 0.1)),
             "joint")
    part("chassis", "body", "sphere", (3.4, 3.6, 1.4), (0, 0.4, 4.3), "joint",
         shade=(0, 0.4, 3.0))
    # the standing spool: rust flanges, a tall coil of wire in sky between them
    sh = (0, 0.6, 8.4)
    part("flange.b", "spool", "cylinder", (4.6, 4.6, 0.35), (0, 0.6, 5.8), "rust", shade=sh)
    part("reel_coil", "spool", "cylinder", (3.6, 3.6, 2.85), (0, 0.6, 8.9), "reel_coil", shade=sh)
    part("flange.t", "spool", "cylinder", (4.6, 4.6, 0.35), (0, 0.6, top - 0.35), "rust",
         shade=sh)
    part("cap", "spool", "cylinder", (1.2, 1.2, 0.3), (0, 0.6, top + 0.2), "joint")
    # the crank rests pointing back, past the flange: its side is the reel's back (a hit from
    # behind winds in), the brass knob reads at 1x against the rust and the sky coil
    rod("crank", "crank", (0, 0.6, top + 0.3), (0, 6.4, top + 0.3), 0.5, "iron")
    rod("knob", "crank", (0, 6.4, top + 0.2), (0, 6.4, top + 2.4), 0.65, "brass")
    # the boom out front: the wire leaves through its eyelet under the hooded lamp
    rod("boom", "neck", (0, -2.2, 4.4), (0, -6.0, 9.8), 0.55, "joint")
    part("hood", "eye", "sphere", (1.3, 1.4, 0.85), (0, -6.4, 10.4), "rust",
         shade=(0, -6.2, 9.2))
    lamps((0, -7.1, 9.9), (1.0, 0.7, 0.9))
    part("eyelet", "eyelet", "cylinder", (0.6, 0.6, 0.25), (0, -7.2, 8.9), "metal",
         (90, 0, 0))


# the box kite: two square cells of sand canvas, a gap between them, four wine longerons
# through both at the corners; its nose (-y) points into the wind; returns its bridle point
# and where the tail ties on
def kite_box(bone, c):
    s, half, y0 = 3.0, 1.8, 5.0
    for cell, y in (("f", -y0), ("b", y0)):
        part(f"canvas.{cell}", bone, "box", (s, half, s), add(c, (0, y, 0)), "kite_canvas",
             shade=add(c, (0, y, 0)))
    for i, (cx, cz) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        a = add(c, (cx * s, -y0 - half - 0.6, cz * s))
        b = add(c, (cx * s, y0 + half + 0.6, cz * s))
        rod(f"longeron{i}", bone, a, b, 0.45, "kite_strut")
    return add(c, (0, -y0 - half, -s)), add(c, (0, y0 + half, -s))


# the diamond kite: sand canvas on a wine spine and cross spar, the cross spar a third down;
# up along the spine, side along the spar, its face toward cross(side, up) (the view: -x in
# the kite's shots); returns its bridle point and its bottom tip
def kite_diamond(bone, c, up=(0, 0, 1), side=(0, 1, 0)):
    face = cross(up, side)

    def at(u, s, f=0.0):
        return add(c, mul(up, u), mul(side, s), mul(face, f))

    top, low, spar, wide = 7.0, -7.5, 2.2, 5.2
    t, b, west, east = at(top, 0), at(low, 0), at(spar, wide), at(spar, -wide)
    sh = at(0.5, 0, -4.0)
    tri("canvas.t", bone, t, west, east, "kite_canvas", sh)
    tri("canvas.b", bone, b, west, east, "kite_canvas", sh)
    rod("spine", bone, at(top + 0.4, 0, 0.3), at(low - 0.4, 0, 0.3), 0.42, "kite_strut")
    rod("spar", bone, at(spar, wide + 0.4, 0.3), at(spar, -wide - 0.4, 0.3), 0.42, "kite_strut")
    return at(spar - 0.6, -0.4, 0.6), b


# the box kite folded for the night: the longerons laid together, the canvas wrapped flat
# round them, the ribbon tied round the middle
def kite_folded(bone, c):
    for cell, y in (("f", -4.4), ("b", 4.4)):
        part(f"canvas.{cell}", bone, "box", (1.6, 2.0, 0.8), add(c, (0, y, 0)), "kite_canvas",
             shade=add(c, (0, y, -1)))
    for i, x in enumerate((-0.9, 0.9)):
        rod(f"longeron{i}", bone, add(c, (x, -7.0, 0.6)), add(c, (x, 7.0, 0.6)), 0.42, "kite_strut")
    part("wrap", bone, "box", (1.9, 0.7, 1.1), c, "kite_ribbon")


# the diamond parked for the night: leaned on the spool's back, its top over the spool, the
# tail wound round the spool's waist
def kite_parked(bone, c):
    kite_diamond(bone, c, unit((0, 0.6, 0.8)), (-1, 0, 0))
    part("wound", bone, "cylinder", (3.75, 3.75, 0.45), (0, 0.6, 7.6), "kite_ribbon")


# the ribbon tail: red segments on a chain of bones from `back` along `way`, flat to the
# view (box: along +y, its side seen; diamond: down, its face seen), a bow at each joint on
# the diamond's
def tail(back, way, n, bows):
    prev = "kite"
    face = (0, 0, 1) if way[2] == 0 else (0, 1, 0)
    for i in range(n):
        a = add(back, tuple(2.4 * i * w for w in way))
        b = add(a, tuple(2.4 * w for w in way))
        BONES.append((f"tail{i}", prev, a, b))
        plate(f"tail{i}", f"tail{i}", mid(a, b), way, face, 1.3, 0.6 if not bows else 0.35,
              "kite_ribbon", 0.12)
        if bows and i > 0:
            plate(f"bow{i}", f"tail{i}", a, face, way, 1.2, 0.4, "kite_ribbon", 0.12)
        prev = f"tail{i}"


(reel_drum if L["reel"] == "drum" else reel_spool)()
REEL_PARTS = [p[0] for p in PARTS]

kc = (0, 0, KZ)
BONES.extend([("kroot", None, (0, 0, 0), (0, 0, 1)), ("kite", "kroot", kc, add(kc, (0, 0, 1)))])
n0 = len(PARTS)
if L["kite"] == "box":
    nose, back = kite_box("kite", kc)
    tail(back, (0, 1, 0), 4, False)
else:
    nose, back = kite_diamond("kite", kc)
    tail(back, (0, 0, -1), 4, True)
BONES.append(("bridle", "kite", nose, add(nose, (0, -1, 0))))
KITE_PARTS = [p[0] for p in PARTS[n0:]]

# calm: the kite rides home on the reel's back
n0 = len(PARTS)
if L["kite"] == "box":
    kite_folded("body", (0, 2.8, 12.2))
else:
    kite_parked("spool", (0, 5.4, 14.0))
PARTS[n0:] = [(f"calm.{p[0]}",) + p[1:] for p in PARTS[n0:]]
CALM_PARTS = [p[0] for p in PARTS[n0:]]

LAMP_WARM = ["lamp_hot", "lamp_off"]
LAMP_DARK = ["lamp", "lamp_hot"]

REST = {b: (0, 0, 0) for b, *_ in BONES}
REST["root"] = REST["kroot"] = REST["body"] = ("loc", 0, 0, 0)


def pose(**bones):
    p = dict(REST)
    for k, v in bones.items():
        p[k.replace("_", ".")] = v
    return p


CRAWL, CALM, RIDE, GUST, WIND, HAUL, STALL, DIVE = 0, 200, 300, 400, 500, 600, 700, 800


# a crawl step i of 4: the drum rolls half a turn over four steps (its two bolts come
# round again), the legs push in turn
def crawl(i):
    a = 25 * math.sin(i * math.pi / 2)
    bob = 0.4 * abs(math.cos(i * math.pi / 2))
    shin = abs(a) * 0.6
    if L["reel"] == "drum":
        return pose(body=("loc", 0, 0, bob), drum=(0, 45 * i, 0), thigh_L=(a, 0, 0),
                    thigh_R=(-a, 0, 0), shin_L=(shin, 0, 0), shin_R=(shin, 0, 0),
                    neck=(4 if bob > 0.2 else -2, 0, 0))
    return pose(body=("loc", 0, 0, bob), thigh_fl=(-a, 0, 0), thigh_br=(-a, 0, 0),
                thigh_fr=(a, 0, 0), thigh_bl=(a, 0, 0), shin_fl=(shin, 0, 0),
                shin_br=(shin, 0, 0), shin_fr=(shin, 0, 0), shin_bl=(shin, 0, 0),
                neck=(4 if bob > 0.2 else -2, 0, 0))


# asleep: the legs tucked, the head down, the kite on its back
def calm():
    if L["reel"] == "drum":
        return pose(body=("loc", 0, 0, -0.6), thigh_L=(-60, 0, 0), thigh_R=(-60, 0, 0),
                    shin_L=(100, 0, 0), shin_R=(100, 0, 0), neck=(50, 0, 0), eye=(20, 0, 0))
    splay = {f"thigh_{k}": (0, 45 if k in ("fl", "bl") else -45, 0)
             for k in ("fl", "fr", "bl", "br")}
    return pose(body=("loc", 0, 0, -1.8), neck=(70, 0, 0), eye=(-30, 0, 0), crank=(0, 180, 0),
                **splay)


# winding: the crank a quarter turn a frame (a ratchet click per notch), the body straining
# down on every other one, the lamp out front nodding with it
def wind(i):
    k = i % 2
    return pose(body=("loc", 0, 0.4 * k, -0.5 - 0.9 * k), crank=(0, -90 * i, 0),
                neck=(-8 + 14 * k, 0, 0), eye=(-6 * k, 0, 0), thigh_fl=(-12 - 10 * k, 0, 0),
                thigh_fr=(-12 - 10 * k, 0, 0), thigh_bl=(12 + 10 * k, 0, 0),
                thigh_br=(12 + 10 * k, 0, 0), shin_fl=(14 * k, 0, 0), shin_fr=(14 * k, 0, 0))


# hauled: the kite pulled down onto the spool and tangled there, the reel on its feet, the
# crank turned out of its way
def haul():
    return pose(crank=(0, 180, 0), neck=(-14, 0, 0))


# cracked: the drum stalls, the crank stuck across, the reel sags, its lamp out
def stall():
    return pose(body=("loc", 0, 0, -1.0), crank=(0, 90, 0), neck=(40, 0, 0), eye=(-10, 0, 0),
                thigh_fl=(10, 0, 0), thigh_fr=(10, 0, 0))


# the kite in the air: nose up (deg; the box pitches its side, the diamond leans its top
# back), sway (the diamond rocks in its face), lift (px), the tail's bends (deg: the box's
# lift it, the diamond's swing it west)
def fly(pitch, sway, lift, bends):
    if L["kite"] == "box":
        p = pose(kite=(-pitch, YAW + sway, 0), kroot=("loc", 0, 0, lift))
    else:
        p = pose(kite=(sway, 0, pitch), kroot=("loc", 0, 0, lift))
    for i, b in enumerate(bends):
        p[f"tail{i}"] = (b, 0, 0)
    return p


BENDS = {
    "box": {
        "ride": ((-70, -10, 20, 25), (-62, -18, 25, 20), (-75, -5, 15, 30), (-66, -14, 22, 18)),
        "gust": ((-30, -10, 10, 10), (12, 6, -8, 10), (16, -8, 10, -8), (13, 10, -6, 8)),
    },
    "diamond": {
        "ride": ((8, 6, -4, -6), (14, 4, -8, 4), (4, 8, 2, -8), (12, 2, -6, 6)),
        "gust": ((30, 10, 0, 0), (62, 12, -10, 8), (66, -6, 10, -8), (60, 10, -8, 10)),
    },
}[L["kite"]]
RIDE_POSE = ((4, -4, 0.0), (7, 3, 0.6), (2, 5, 0.2), (6, -2, -0.3))
GUST_POSE = ((9, 0, 0.4), (14, -3, 1.2), (15, 2, 1.4), (14, -2, 1.3))

ACTIONS = {
    "crawl": [(CRAWL + 8 * i, crawl(i)) for i in range(5)],
    "calm": [(CALM, calm())],
    # slack between gusts: the kite nods low, the ribbon hangs
    "ride": [(RIDE + 20 * i, fly(*RIDE_POSE[i], BENDS["ride"][i])) for i in range(4)],
    # a gust holds the wire taut: the kite leans back and climbs, the ribbon streams
    "gust": [(GUST + 10 * i, fly(*GUST_POSE[i], BENDS["gust"][i])) for i in range(4)],
    "wind": [(WIND + 6 * i, wind(i)) for i in range(5)],
    "haul": [(HAUL, haul())],
    "stall": [(STALL, stall())],
    # reeled in a dive: the kite tips its top into the wire's pull, the ribbon trails up
    "dive": [(DIVE, fly(-28, 0, -1.0, (-40, -10, 6, 4))), (DIVE + 10, fly(-40, 3, -1.8,
                                                                       (-55, -14, 8, 6)))],
}

FACINGS = ("down", "up", "right")
REEL_HIDE = KITE_PARTS + CALM_PARTS
SHOTS = []
for f in FACINGS:
    SHOTS.append((f"reel_crawl_{f}", "crawl", f, [CRAWL + 8 * i for i in range(4)],
                  REEL_HIDE + LAMP_WARM))
    SHOTS.append((f"reel_calm_{f}", "calm", f, [CALM], KITE_PARTS + LAMP_DARK))
    SHOTS.append((f"reel_wind_{f}", "wind", f, [WIND + 6 * i for i in range(4)],
                  REEL_HIDE + ["lamp", "lamp_off"]))
    SHOTS.append((f"reel_haul_{f}", "haul", f, [HAUL], KITE_PARTS + ["lamp", "lamp_off"]))
    SHOTS.append((f"reel_stall_{f}", "stall", f, [STALL], REEL_HIDE + LAMP_DARK))
KITE_HIDE = REEL_PARTS + CALM_PARTS
SHOTS += [
    ("kite_ride", "ride", "right", [RIDE + 20 * i for i in range(4)], KITE_HIDE),
    ("kite_gust", "gust", "right", [GUST + 10 * i for i in range(4)], KITE_HIDE),
    ("kite_dive", "dive", "right", [DIVE, DIVE + 10], KITE_HIDE),
]
MARKS = {"eyelet": "eyelet", "bridle": "bridle"}
