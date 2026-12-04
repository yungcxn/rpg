# the skill tree menu's buds (crew tree-menu-2, mockup): the sprites that sit on the node spots
# of tree_menu.py, and the wooden boards the info line is written on. One bud, recolored per
# branch by the composer (the petal ramp purple pink peach snow is swapped whole).
# shots: locked (a dormant winter bud), bloom (7 frames: the green bud, two swells, opening,
# open with overshoot, settled = the owned flower), board (the info line's two boards), tag
# (the branch name's small board).
# run: blender -b --factory-startup -P agent/blender/export.py -- agent/blender/tree_buds.py
#      <out.tri>, then px raster <out.tri> <shot> (the tree-menu-2 px copy: petal, sepal, ...).

import math

CELL = (256, 48)
GROUND = (128, 44)
TILT = 0.0
BONES = [("root", None, (0, 0, 0), (0, 0, 10))]
ACTIONS = {"rest": [(0, {})]}
PARTS = []


def norm(a):
    n = math.sqrt(sum(x * x for x in a)) or 1.0
    return tuple(x / n for x in a)


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def dot(a, b):
    return sum(x * y for x, y in zip(a, b))


def lerp(a, b, t):
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def euler(u, n, w):
    # export.py's Rz Ry Rx in degrees turning x, y, z onto u, n, w (shapes.py)
    b = math.asin(max(-1.0, min(1.0, -u[2])))
    a = math.atan2(n[2], w[2])
    c = math.atan2(u[1], u[0])
    return tuple(math.degrees(x) for x in (a, b, c))


def leaf(name, center, w, n, size, mat):
    w = norm(w)
    n = norm(tuple(x - y * dot(n, w) for x, y in zip(n, w)))
    u = cross(n, w)
    PARTS.append((name, "root", "sphere", size, center, euler(u, n, w), mat, None))


# (open t, scale): green bud, swell, swell, opening, opening, open overshoot, settled
STAGES = [(0.0, 1.0), (0.0, 1.22), (0.12, 1.4), (0.45, 1.3), (0.8, 1.22), (1.0, 1.28), (1.0, 1.12)]
BUDS = []


K = 1.45


def bud(k, t, s):
    names = []
    s *= K
    base_z = (3.2 + 3.8 * t) * K
    base = (0.0, -1.5 * t, base_z)
    for i in range(5):
        phi = math.radians(90 + 72 * i)
        o = (math.cos(phi), 0.0, math.sin(phi))
        rad = (math.cos(phi), math.sin(phi), 0.0)
        c = norm((rad[0] * 0.22, rad[1] * 0.22, 1.0))
        d = norm(lerp(c, o, t))
        nrm = lerp(rad, norm((-o[0] * 0.3, -1.0, -o[2] * 0.3)), t)
        ln = (5.6 - 0.4 * t) * s
        wd = (2.3 + 0.2 * t) * s
        center = tuple(b + x * ln * 0.5 for b, x in zip(base, d))
        nm = f"petal{k}_{i}"
        leaf(nm, center, d, nrm, (wd, 0.8 * s, ln * 0.5), "petal")
        names.append(nm)
    for i in range(3):
        phi = math.radians(90 + 120 * i + 60)
        rad = (math.cos(phi), math.sin(phi), 0.0)
        closed = norm((rad[0] * 0.35, rad[1] * 0.35, 1.0))
        down = norm((math.cos(phi) * 1.0, 0.4, -0.5 + 0.3 * math.sin(phi)))
        d = norm(lerp(closed, down, min(1.0, t * 1.3)))
        ln = (6.4 - 2.0 * t) * s
        center = (d[0] * ln * 0.45, d[1] * ln * 0.45 - 0.8 * (1 - t), 2.2 * K + d[2] * ln * 0.45)
        nm = f"sepal{k}_{i}"
        leaf(nm, center, d, rad, ((2.6 - 0.8 * t) * s, 0.8 * s, ln * 0.5), "sepal")
        names.append(nm)
    if t >= 0.4:
        nm = f"pistil{k}"
        PARTS.append((nm, "root", "sphere", (1.7 * K, 1.2, 1.7 * K), (0.0, -2.6 * K, base_z), (0, 0, 0), "pistil",
                      None))
        names.append(nm)
    BUDS.append(names)


for k, (t, s) in enumerate(STAGES):
    bud(k, t, s)

PARTS.append(("stem", "root", "cylinder", (1.6, 1.6, 2.6), (0.0, 0.4, 2.4), (0, 0, 0), "bark", None))
PARTS.append(("winter", "root", "sphere", (3.0, 2.6, 4.6), (0.0, 0.0, 7.4), (0, 0, 0), "budscale", None))
PARTS.append(("winter_tip", "root", "cone", (1.8, 1.8, 2.2), (0.0, 0.0, 12.6), (0, 0, 0), "budscale", None))

# the info line's boards: two planks, a little uneven, nailed; a sprig of leaves at a corner
BOARD = []


def board_part(name, shape, size, at, mat, rot=(0, 0, 0)):
    PARTS.append((name, "root", shape, size, at, rot, mat, None))
    BOARD.append(name)


board_part("plank_top", "box", (116, 2.5, 7.5), (0, -2, 30), "plank", (0, 0.6, 0))
board_part("plank_low", "box", (114, 2.5, 7.4), (1.5, -2, 15.2), "plank", (0, -0.4, 0))
for i, (x, z) in enumerate(((-110, 30), (110, 30), (-108, 15), (111, 15))):
    board_part(f"nail{i}", "sphere", (1.3, 1.0, 1.3), (x, -5, z), "iron")
for i, (x, z, r) in enumerate(((-118, 38, 5.5), (-112, 40, 4.5), (-121, 31, 4.2), (-106, 37, 3.8))):
    board_part(f"sprig{i}", "sphere", (r, r * 0.6, r * 0.85), (x, -7, z), "leaf")

TAG = []
PARTS.append(("tag", "root", "box", (40, 2.5, 6.6), (0, -2, 30), (0, 0, 0), "plank", None))
TAG.append("tag")
for i, x in enumerate((-36, 36)):
    PARTS.append((f"tagnail{i}", "root", "sphere", (1.2, 1.0, 1.2), (x, -5, 30), (0, 0, 0), "iron", None))
    TAG.append(f"tagnail{i}")

ALL = [p[0] for p in PARTS]
BUD_ALL = [n for names in BUDS for n in names]


def hide_except(keep):
    keep = set(keep)
    return [n for n in ALL if n not in keep]


SHOTS = [
    ("locked", "rest", "down", [0], hide_except(["stem", "winter", "winter_tip"])),
    ("bloom", "rest", "down", [0] * len(STAGES), [hide_except(["stem"] + names) for names in BUDS]),
    ("board", "rest", "down", [0], hide_except(BOARD)),
    ("tag", "rest", "down", [0], hide_except(TAG)),
]
