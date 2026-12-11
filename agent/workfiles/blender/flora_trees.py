# forest flora (m6, kb/world-plan.txt 3e): tree species and undergrowth rendered whole in the
# world's view (TILT 1, like house.py) and rasterized into sheet tiles. FLORA picks one:
#   pine: layered cones on a dark trunk; birch: a slim white trunk with ink dashes and a light
#   airy crown; willow: a weeping willow on the pond; stump: a cut trunk with roots; log: a
#   fallen trunk along x; pine2, pine3, birch2, birch3, mixed3: groups with touching crowns.
# units are art px (M px a meter), x right, y away from the viewer, z up. Crown masses share a
# proxy shade center so each reads as one lit volume. Exported by agent/workfiles/blender/export.py;
# into the sheet: agent/workfiles/art/flora/forest/sheet.txt.

import math
import os
import random

import bmesh

M = 12.5
TILT = 1.0
FLORA = os.environ.get("FLORA", "pine")

PARTS = []


def part(name, build, mat, shade=None):
    PARTS.append((f"{name}.{len(PARTS)}", "root", build, (1, 1, 1), (0, 0, 0), (0, 0, 0),
                  mat, shade))


def cone(x, y, z, depth, r0, r1, seg=12, jag=0.0, rng=None):
    def build(bm):
        res = bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r0, radius2=r1,
                                    depth=depth)
        rim = [v for v in res["verts"] if jag and v.co.z < 0 and v.co.xy.length > 0.1]
        for i, v in enumerate(rim):
            bough = i % 2 == 0
            k = 1 + rng.uniform(0, jag) if bough else 1 - 2 * jag
            v.co.x *= k
            v.co.y *= k
            if bough:
                v.co.z -= rng.uniform(0.5, 1.0) * jag * depth
        bmesh.ops.translate(bm, vec=(x, y, z + depth / 2), verts=res["verts"])
        for f in bm.faces:
            f.smooth = True
    return build


def rod(a, b, r0, r1=None, seg=8):
    def build(bm):
        ax, ay, az = a
        bx, by, bz = b
        d = (bx - ax, by - ay, bz - az)
        n = math.sqrt(sum(c * c for c in d))
        res = bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r0,
                                    radius2=r0 if r1 is None else r1, depth=n)
        from mathutils import Vector
        q = Vector((0, 0, 1)).rotation_difference(Vector(d).normalized())
        bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=q.to_matrix(), verts=res["verts"])
        bmesh.ops.translate(bm, vec=((ax + bx) / 2, (ay + by) / 2, (az + bz) / 2),
                            verts=res["verts"])
        for f in bm.faces:
            f.smooth = True
    return build


def ball(x, y, z, r, sz=1.0):
    def build(bm):
        res = bmesh.ops.create_uvsphere(bm, u_segments=8, v_segments=6, radius=r)
        for v in res["verts"]:
            v.co.z *= sz
        bmesh.ops.translate(bm, vec=(x, y, z), verts=res["verts"])
        for f in bm.faces:
            f.smooth = True
    return build


def crown(rng, cx, cz, rx, rz, n, r, mat, sz=1.0, cy=0.0, center=None):
    center = center or (cx, cy, cz)
    for _ in range(n):
        a = rng.uniform(0, 2 * math.pi)
        t = math.sqrt(rng.uniform(0, 1))
        x = cx + math.cos(a) * rx * t
        z = cz + math.sin(a) * rz * t
        y = cy + rng.uniform(-rx, rx) * 0.4
        part("leaf", ball(x, y, z, r * rng.uniform(0.75, 1.15), sz), mat, center)


def pine_at(rng, ox, oy, s):
    part("trunk", rod((ox, oy, -1), (ox, oy, 24 * s), 3.2 * s, 1.6 * s), "bark_dark")
    tiers = 6
    for i in range(tiers):
        t = i / (tiers - 1)
        z = (13 + i * 7.6) * s
        r = (14.5 * (1 - t) + 4.5 * t) * s
        depth = (11 - 3 * t) * s
        part("tier", cone(ox + rng.uniform(-0.6, 0.6), oy, z, depth, r, 0.6, seg=18, jag=0.2,
                          rng=rng), "leaf_deep")


def birch_at(rng, ox, oy, s, lean, center=None):
    top = (ox + lean * s, oy, 46 * s)
    part("trunk", rod((ox, oy, -1), top, 1.6 * s, 1.0 * s), "vampire_cold_skin")
    for (z, side) in ((30, -1), (36, 1), (41, -1)):
        x = ox + (lean / 46 + 0.0174) * s * z
        part("branch", rod((x, oy, z * s), (x + side * 7 * s, oy - 1, (z + 7) * s), 0.6, 0.4),
             "vampire_cold_skin")
    for z in (4, 9, 13, 18, 23, 27, 33, 39):
        x = ox + 0.022 * lean * s * z + rng.choice((-0.9, 0.9)) * s
        part("dash", rod((x - 0.9, oy - 1.5 * s, z * s), (x + 0.9, oy - 1.5 * s, z * s + 0.3),
                         0.55), "tripod_string")
    crown(rng, ox + lean * s - 0.5 * s, 46 * s, 9 * s, 14 * s, 80, 2.4 * s, "leaf", cy=oy,
          center=center)


# undergrowth at a group's foot: low dark shrubs that close the gaps between its trunks
def shrubs(rng, x0, x1, oy):
    n = max(2, round((x1 - x0) / 3.5))
    for i in range(n + 1):
        x = x0 + (x1 - x0) * i / n
        part("shrub", ball(x, oy + rng.uniform(-1.5, 1.5), 2.2, rng.uniform(2.6, 3.4), 0.7),
             "leaf_deep", ((x0 + x1) / 2, oy, 0))


def pine():
    pine_at(random.Random(7), 0, 0, 1.0)
    return (32, 64), (16.0, 62.0)


def birch():
    birch_at(random.Random(11), 0, 0, 1.0, 1.5)
    return (32, 64), (16.0, 62.0)


# groups (the user 2026-12-06: trees cluster, no air between trunks): pines stand in rows
# with touching boughs, the back one taller; birches grow as one clump of stems leaning apart
# under a shared crown; the mixed group a tall pine behind a birch and a young pine
def pine2():
    rng = random.Random(21)
    pine_at(rng, 11, 7, 0.92)
    pine_at(rng, -11, 0, 0.95)
    shrubs(rng, -11, 11, 1)
    return (64, 64), (32.0, 62.0)


def pine3():
    rng = random.Random(23)
    pine_at(rng, 1, 10, 1.12)
    pine_at(rng, -20, 2, 0.9)
    pine_at(rng, 20, 0, 0.97)
    shrubs(rng, -20, 20, 0)
    return (80, 80), (40.0, 78.0)


def birch2():
    rng = random.Random(25)
    center = (0, 0, 46)
    birch_at(rng, -2, 2, 0.92, -6, center)
    birch_at(rng, 3, 0, 0.88, 6, center)
    shrubs(rng, -6, 7, 1)
    return (48, 64), (24.0, 62.0)


def birch3():
    rng = random.Random(27)
    center = (0, 0, 44)
    birch_at(rng, 0, 3, 0.92, 1, center)
    birch_at(rng, -5, 1, 0.88, -11, center)
    birch_at(rng, 6, 0, 0.85, 12, center)
    shrubs(rng, -9, 10, 1)
    return (64, 64), (32.0, 62.0)


def mixed3():
    rng = random.Random(29)
    pine_at(rng, 4, 10, 1.12)
    birch_at(rng, -15, 2, 1.0, 1)
    pine_at(rng, 21, 0, 0.8)
    shrubs(rng, -15, 21, 0)
    return (80, 80), (40.0, 78.0)


# weeping willow from photos: a short thick trunk forks low into leaning limbs; twigs arch up
# and out from the crown top, then fall in long tapering tresses, a curtain to near the
# ground, shortest at the front where the trunk shows, ragged ends; darker tresses behind
def tress(rng, x, y, z0, z1, mat, r):
    out = rng.uniform(1.04, 1.12)
    pts = [(x * 0.3, y * 0.3, z0 + 5), (x * 0.7, y * 0.7, z0 + 5), (x, y, z0 + 1)]
    k = 3
    for i in range(1, k + 1):
        t = i / k
        pts.append((x * (out + 0.1 * t), y * (out + 0.05 * t) - 0.5 * t,
                    z0 + (z1 - z0) * t ** 1.2))
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        f = max(0, i - 2) / k
        part("tress", rod(a, b, r * (1 - 0.55 * f), r * (1 - 0.55 * min(1, f + 0.33)), seg=6),
             mat, (9, 6, 24))


def willow():
    rng = random.Random(5)
    part("trunk", rod((0, 0, -1), (-1, 0, 14), 3.6, 3.0), "bark")
    part("root", rod((0, 0, 0.5), (-5, -2, -0.5), 1.6, 0.8), "bark_root")
    part("root", rod((0, 0, 0.5), (5, -1, -0.5), 1.4, 0.7), "bark_root")
    for (tx, tz, r) in ((-11, 31, 1.8), (2, 35, 2.0), (12, 30, 1.6)):
        part("limb", rod((-1, 0, 12), (tx, 2, tz), r * 1.2, r * 0.6), "bark")
    crown(rng, 0, 33, 12, 5, 30, 2.6, "leaf_deep", sz=0.7, cy=2, center=(9, 6, 24))
    for i in range(30):
        a = math.pi * i / 29
        x = math.cos(a) * rng.uniform(13, 18)
        y = math.sin(a) * rng.uniform(4, 8)
        tress(rng, x, y, 34 + rng.uniform(-2, 2), rng.uniform(3, 9), "leaf_deep", 1.6)
    for i in range(44):
        a = math.pi * (1 + i / 43)
        side = abs(math.cos(a))
        if side < 0.25 and rng.random() < 0.7:
            continue
        x = math.cos(a) * rng.uniform(9, 19) * (0.7 + 0.3 * side)
        y = math.sin(a) * rng.uniform(3, 7)
        z1 = 22 - 18 * side + rng.uniform(-3, 4)
        tress(rng, x, y, 36 + rng.uniform(-2, 1), z1, "leaf_deep", 1.25)
    return (48, 64), (24.0, 62.0)


def stump():
    rng = random.Random(3)
    part("trunk", rod((0, 0, -1), (0, 0, 5), 5.0, 4.6, seg=12), "bark")
    part("cut", rod((0, 0, 5), (0, 0, 5.8), 4.2, seg=12), "wood_end")
    for i in range(4):
        a = math.pi * (0.1 + 0.27 * i) + rng.uniform(-0.2, 0.2)
        part("root", rod((0, 0, 1.2), (math.cos(a) * 7, -math.sin(a) * 4, -0.5), 1.4, 0.6),
             "bark_root")
    return (16, 16), (8.0, 13.0)


def log():
    part("trunk", rod((-12, 0, 4.4), (12, 0, 4.4), 4.6, 4.0, seg=12), "bark")
    part("end", rod((12, 0, 4.4), (12.6, 0, 4.4), 3.6, seg=12), "wood_end")
    part("butt", rod((-12.6, 0, 4.4), (-12, 0, 4.4), 4.2, seg=12), "wood_end")
    return (32, 16), (16.0, 12.0)


CELL, GROUND = {"pine": pine, "birch": birch, "willow": willow, "stump": stump, "log": log,
                "pine2": pine2, "pine3": pine3, "birch2": birch2, "birch3": birch3,
                "mixed3": mixed3}[FLORA]()

BONES = [("root", None, (0, 0, 0), (0, 0, 1))]
ACTIONS = {"still": [(0, {"root": (0, 0, 0)})]}
SHOTS = [(FLORA, "still", "down", [0], [])]
