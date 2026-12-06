# forest flora (m6, kb/world-plan.txt 3e): tree species and undergrowth rendered whole in the
# world's view (TILT 1, like house.py) and rasterized into sheet tiles. FLORA picks one:
#   pine: layered cones on a dark trunk; birch: a slim white trunk with ink dashes and a light
#   airy crown; willow: a dome over a short thick trunk, strands drooping to the ground (the
#   pond); stump: a cut trunk with roots; log: a fallen trunk along x.
# units are art px (M px a meter), x right, y away from the viewer, z up. Crown masses share a
# proxy shade center so each reads as one lit volume. Exported by agent/blender/export.py;
# into the sheet: agent/art/flora3/sheet.txt.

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


def crown(rng, cx, cz, rx, rz, n, r, mat, sz=1.0):
    center = (cx, 0, cz)
    for _ in range(n):
        a = rng.uniform(0, 2 * math.pi)
        t = math.sqrt(rng.uniform(0, 1))
        x = cx + math.cos(a) * rx * t
        z = cz + math.sin(a) * rz * t
        y = rng.uniform(-rx, rx) * 0.4
        part("leaf", ball(x, y, z, r * rng.uniform(0.75, 1.15), sz), mat, center)


def pine():
    rng = random.Random(7)
    part("trunk", rod((0, 0, -1), (0, 0, 24), 3.2, 1.6), "bark_dark")
    tiers = 6
    for i in range(tiers):
        t = i / (tiers - 1)
        z = 13 + i * 7.6
        r = 14.5 * (1 - t) + 4.5 * t
        depth = 11 - 3 * t
        part("tier", cone(rng.uniform(-0.6, 0.6), 0, z, depth, r, 0.6, seg=18, jag=0.2,
                          rng=rng), "leaf_deep")
    return (32, 64), (16.0, 62.0)


def birch():
    rng = random.Random(11)
    top = (1.5, 0, 46)
    part("trunk", rod((0, 0, -1), top, 1.6, 1.0), "vampire_cold_skin")
    for (z, s) in ((30, -1), (36, 1), (41, -1)):
        x = 0.05 * z
        part("branch", rod((x, 0, z), (x + s * 7, -1, z + 7), 0.6, 0.4), "vampire_cold_skin")
    for z in (4, 9, 13, 18, 23, 27, 33, 39):
        x = 0.033 * z + rng.choice((-0.9, 0.9))
        part("dash", rod((x - 0.9, -1.5, z), (x + 0.9, -1.5, z + 0.3), 0.55), "tripod_string")
    crown(rng, 1, 46, 9, 14, 80, 2.4, "leaf")
    return (32, 64), (16.0, 62.0)


def willow():
    rng = random.Random(5)
    part("trunk", rod((0, 0, -1), (0, 0, 22), 3.2, 2.4), "bark")
    for s in (-1, 1):
        part("bough", rod((0, 0, 18), (s * 9, 0, 30), 1.6, 1.0), "bark")
    crown(rng, 0, 40, 18, 11, 70, 3.6, "leaf_deep", sz=0.8)
    for i in range(44):
        a = math.pi * (0.03 + 0.94 * i / 43)
        if abs(a - math.pi / 2) < 0.22:
            continue
        x = math.cos(a) * rng.uniform(15, 21)
        y = -math.sin(a) * rng.uniform(3, 8)
        z0 = 36 + rng.uniform(-3, 3)
        z1 = rng.uniform(5, 14)
        part("strand", rod((x, y, z0), (x * 1.08, y - 1, z1), 0.9, 0.5, seg=6), "leaf",
             (0, 0, 40))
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


CELL, GROUND = {"pine": pine, "birch": birch, "willow": willow, "stump": stump,
                "log": log}[FLORA]()

BONES = [("root", None, (0, 0, 0), (0, 0, 1))]
ACTIONS = {"still": [(0, {"root": (0, 0, 0)})]}
SHOTS = [(FLORA, "still", "down", [0], [])]
