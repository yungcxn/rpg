# the skill tree menu's buds and flowers: the sprites that sit on the node spots of tree_menu.py,
# and the wooden boards the info line is written on. One rig per branch kind: a round bud in a
# leaf cup with a lens of the kind's color, a radial flower of its own petal family, and the
# level flowers (petal rings grown like a double flower, 1 to 5).
# shots: locked (a dark seam pod), dear (a bud with hanging leaves, no lens), bloom_<kind> (7
# frames: the bud, two swells, opening, open with overshoot, settled = the owned flower),
# level_<kind> (5 frames, ring steps 1 to 5), burst_<kind> (4 flying petals), board, tag.
# run: blender -b --factory-startup -P agent/workfiles/blender/export.py -- agent/workfiles/blender/tree_buds.py
#      <out.tri>, then zig build px -- treebuds <out.tri> (agent/tool/px/tree_bud.zig).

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



K = 1.45
KINDS = ["blade", "body", "signal", "hands", "forms", "cyborg", "vampire", "wolf", "pirate",
         "zombie"]
# per kind: petal shape, count, start radius, length, half width, half thickness, cup degrees
SPEC = {
    "blade": ("cone", 8, 1.0, 9.0, 1.9, 0.7, 12),
    "body": ("sphere", 6, 1.2, 8.8, 3.5, 0.8, 16),
    "signal": ("cone", 5, 0.8, 10.0, 3.6, 0.7, 10),
    "hands": ("sphere", 14, 1.6, 8.2, 1.0, 0.6, 14),
    "forms": ("sphere", 3, 1.0, 9.8, 4.9, 0.9, 16),
    "cyborg": ("box", 6, 4.4, 5.6, 2.0, 1.1, 6),
    "vampire": ("cone", 5, 0.8, 10.0, 3.2, 0.7, 12),
    "wolf": ("cone", 14, 1.4, 9.8, 1.1, 0.6, 10),
    "pirate": ("cone", 4, 0.6, 10.6, 3.6, 0.7, 10),
    "zombie": ("sphere", 5, 2.0, 8.0, 3.1, 0.7, 14),
}
HUB = {
    "blade": ("sphere", 2.2, 0.0),
    "body": ("sphere", 3.0, 0.0),
    "signal": ("sphere", 2.0, 0.0),
    "hands": ("sphere", 3.8, 0.0),
    "forms": ("sphere", 1.8, 0.0),
    "cyborg": ("cylinder", 3.2, 0.0),
    "vampire": ("sphere", 2.8, 0.0),
    "wolf": ("sphere", 2.4, 0.0),
    "pirate": ("sphere", 2.6, 0.0),
    "zombie": ("sphere", 2.0, 0.0),
}
FLOWER = 0.74
BUD_LIFT = 3.0
OPEN_LIFT = 2.5
LEVEL_FIT = [0.7, 0.66, 0.66, 0.78, 0.78]
STAGES = [(0.0, 1.0), (0.0, 1.22), (0.12, 1.4), (0.45, 1.3), (0.8, 1.22), (1.0, 1.28), (1.0, 1.12)]
GROUPS = {}
_cur = []


def add(name, shape, size, center, rot, mat):
    PARTS.append((name, "root", shape, size, center, rot, mat, None))
    _cur.append(name)


def fresh(key):
    global _cur
    _cur = []
    GROUPS[key] = _cur


def petal(tag, kind, i, n, phase, hub, t, scale, cup, y_off, mat, rad0=None, ln=None, wd=None):
    shape, _count, r0, length, width, thick, _cup = SPEC[kind]
    if rad0 is None:
        rad0 = r0
    ln = (length if ln is None else ln) * scale
    wd = (width if wd is None else wd) * scale * (0.8 + 0.2 * scale)
    a = math.radians(90 + phase + 360.0 * i / n)
    o = (math.cos(a), 0.0, math.sin(a))
    c = math.radians(cup)
    d_open = norm((o[0] * math.cos(c), -math.sin(c), o[2] * math.cos(c)))
    ring = (math.cos(a), math.sin(a), 0.0)
    d_closed = norm((ring[0] * 0.3, ring[1] * 0.3, 1.0))
    d = norm(lerp(d_closed, d_open, t))
    nrm = lerp(ring, norm((-o[0] * 0.3, -1.0, -o[2] * 0.3)), t)
    start = (hub[0] + d[0] * rad0 * scale, hub[1] + d[1] * rad0 * scale + y_off,
             hub[2] + d[2] * rad0 * scale)
    center = tuple(b + x * ln * 0.5 for b, x in zip(start, d))
    nm = f"{tag}_p{i}"
    w = norm(d)
    n2 = norm(tuple(x - y * dot(nrm, w) for x, y in zip(nrm, w)))
    u = cross(n2, w)
    add(nm, shape, (wd, thick * scale, ln * 0.5), center, euler(u, n2, w), mat)


def hubs(tag, kind, hub, scale=1.0, raise_y=0.0):
    shape, r, _ = HUB[kind]
    mat = "hub_" + kind
    at = (hub[0], hub[1] - 0.8 + raise_y, hub[2])
    r *= scale
    if shape == "cylinder":
        add(tag + "_hub", "cylinder", (r, r, 1.2), at, (90, 0, 0), mat)
    else:
        add(tag + "_hub", "sphere", (r, r * 0.55, r), at, (0, 0, 0), mat)
    if kind == "hands":
        for k in range(7):
            a = math.radians(k * 360 / 7 + 10)
            add(f"{tag}_seed{k}", "sphere", (0.8, 0.5, 0.8),
                (at[0] + math.cos(a) * 2.5 * scale, at[1] - 1.4, at[2] + math.sin(a) * 2.5 * scale),
                (0, 0, 0), "pet_sand")


def cup(tag, t, s, droop=0.0, ball=True, lens=None, lift=0.0):
    base_z = 2.4 * K + lift
    for i in range(5):
        phi = math.radians(306 - 72 * i)
        rad = (math.cos(phi), math.sin(phi), 0.0)
        closed = norm((rad[0] * 0.5, rad[1] * 0.5, 1.0))
        down = norm((rad[0] * 1.0, rad[1] * 0.8 - 0.2, -0.12 if droop else -0.45))
        k = min(1.0, max(t * 1.4, droop))
        d = norm(lerp(closed, down, k))
        ln = (6.6 - 2.2 * k) * s
        wd = (2.7 - 0.5 * k) * s
        at = (rad[0] * 1.2, rad[1] * 1.2, base_z)
        center = tuple(b + x * ln * 0.5 for b, x in zip(at, d))
        w = norm(d)
        n2 = norm(tuple(x - y * dot(rad, w) for x, y in zip(rad, w)))
        u = cross(n2, w)
        add(f"{tag}_leaf{i}", "sphere", (wd, 0.8 * s, ln * 0.5), center, euler(u, n2, w), "sepal")
    if ball:
        r = 4.7 * s
        add(tag + "_ball", "sphere", (r, r * 0.95, r), (0.0, -0.3, base_z + 3.2 * s), (0, 0, 0), "ball")
    if lens:
        add(tag + "_lens", "sphere", (1.5 * s, 0.9 * s, 3.4 * s),
            (0.0, -4.7 * s, base_z + 3.8 * s), (0, 0, 0), lens)


def bloom_frame(kind, k, t, s):
    fresh(f"bloom_{kind}_{k}")
    tag = f"b_{kind}_{k}"
    lift = BUD_LIFT * (1.0 - t) + OPEN_LIFT * t
    low, top = -0.2 + 2.0 * t, 5.0 + BUD_LIFT * (1.0 - t)
    add(tag + "_stem", "cylinder", (1.6, 1.6, (top - low) / 2), (0.0, 0.4, (top + low) / 2), (0, 0, 0), "stem")
    hub = (0.0, -1.5 * t, (3.2 + 3.8 * t) * K)
    cup(tag, t, s * K * (1.0 - 0.2 * t), ball=t < 0.45, lens=("pet_" + kind) if t < 0.45 else None,
        lift=lift)
    if t > 0.0:
        shape, n, r0, length, width, thick, cupd = SPEC[kind]
        for i in range(n):
            petal(tag, kind, i, n, 0, hub, t, s * K * 0.9 * FLOWER, cupd, 0.0, "pet_" + kind)
        if t >= 0.45:
            hubs(tag, kind, hub, s * K * 0.6 * FLOWER)


LEVELS = [
    [(0.62, 22, 0.0, "main", 0)],
    [(0.85, 16, 0.0, "main", 0)],
    [(1.0, 6, 1.1, "back", 1), (0.8, 22, -0.5, "main", 0)],
    [(1.0, 6, 1.4, "back", 1), (0.82, 16, -0.2, "main", 0), (0.62, 34, -1.1, "snow", 1)],
    [(1.02, 6, 1.8, "back", 1), (0.84, 14, 0.0, "main", 0), (0.66, 30, -0.9, "snow", 1),
     (0.4, 52, -1.8, "sand", 0)],
]


def level_frame(kind, k):
    fresh(f"level_{kind}_{k}")
    tag = f"l_{kind}_{k}"
    add(tag + "_stem", "cylinder", (1.6, 1.6, 1.6), (0.0, 0.4, 3.4), (0, 0, 0), "stem")
    hub = (0.0, -1.5, 7.0 * K)
    cup(tag, 1.0, 1.12 * K * 0.82, ball=False, lift=2.5)
    shape, n, r0, length, width, thick, cupd = SPEC[kind]
    sc = 1.12 * K * 0.9 * LEVEL_FIT[k]
    for r, (size, cup_deg, y, which, phase) in enumerate(LEVELS[k]):
        mat = {"main": "pet_" + kind, "back": "bk_" + kind, "snow": "pet_snow", "sand": "pet_sand"}[which]
        count = n
        for i in range(count):
            petal(f"{tag}_r{r}", kind, i, count, 180.0 / count * phase,
                  hub, 1.0, sc * size, cup_deg + cupd * 0.0, y, mat)
    hubs(tag, kind, hub, (0.9 + 0.12 * k) * LEVEL_FIT[k], -0.6 * len(LEVELS[k]))


def burst_frame(kind, k):
    fresh(f"burst_{kind}_{k}")
    tag = f"u_{kind}_{k}"
    big = k % 2
    snow = k // 2
    shape, n, r0, length, width, thick, cupd = SPEC[kind]
    mat = "pet_snow" if snow else "pet_" + kind
    scale = (0.55 if not big else 0.8)
    hub = (0.0, 0.0, 8.0)
    ln = length * scale
    wd = width * scale
    a = 0.6
    d = norm((math.cos(a), 0.0, math.sin(a)))
    nrm = (0.0, -1.0, 0.0)
    center = tuple(b - x * ln * 0.0 for b, x in zip(hub, d))
    n2 = norm(tuple(x - y * dot(nrm, d) for x, y in zip(nrm, d)))
    u = cross(n2, d)
    add(tag, shape, (wd, thick, ln * 0.5), center, euler(u, n2, d), mat)


for kd in KINDS:
    for k, (t, s) in enumerate(STAGES):
        bloom_frame(kd, k, t, s)
    for k in range(5):
        level_frame(kd, k)
    for k in range(4):
        burst_frame(kd, k)

fresh("locked")
add("pod_l", "sphere", (2.9, 2.6, 5.8), (-1.5, 0.0, 8.0), (0, 0, 0), "pod")
add("pod_r", "sphere", (2.9, 2.6, 5.8), (1.5, 0.0, 8.0), (0, 0, 0), "pod")
add("pod_stem", "cylinder", (1.6, 1.6, 2.6), (0.0, 0.4, 2.4), (0, 0, 0), "stem")
fresh("dear")
add("dear_stem", "cylinder", (1.6, 1.6, 2.6 + BUD_LIFT / 2), (0.0, 0.4, 2.4 + BUD_LIFT / 2), (0, 0, 0), "stem")
cup("dear", 0.0, 1.45, droop=1.0, lift=BUD_LIFT)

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


def hide_except(keep):
    keep = set(keep)
    return [n for n in ALL if n not in keep]


SHOTS = [
    ("locked", "rest", "down", [0], hide_except(GROUPS["locked"])),
    ("dear", "rest", "down", [0], hide_except(GROUPS["dear"])),
]
for kd in KINDS:
    SHOTS.append((f"bloom_{kd}", "rest", "down", [0] * 7,
                  [hide_except(GROUPS[f"bloom_{kd}_{k}"]) for k in range(7)]))
    SHOTS.append((f"level_{kd}", "rest", "down", [0] * 5,
                  [hide_except(GROUPS[f"level_{kd}_{k}"]) for k in range(5)]))
    SHOTS.append((f"burst_{kd}", "rest", "down", [0] * 4,
                  [hide_except(GROUPS[f"burst_{kd}_{k}"]) for k in range(4)]))
SHOTS.append(("board", "rest", "down", [0], hide_except(BOARD)))
SHOTS.append(("tag", "rest", "down", [0], hide_except(TAG)))
