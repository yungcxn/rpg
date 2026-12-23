# the dragon's body sets: SET a ember, b night wing, c iron back, d bone horn, e storm fin;
# LV 1 2 3. posed frame by frame, in cell px (Draw): x, y as on the screen, near = px toward the
# viewer. a body is one table (SPEC) for both facings; heads and hide marks are drawn grids
# (scratch/bodies/dragon/draw.txt, laid on the marks head, trunk and hip). units art px

import math
import os

import bmesh

S = os.environ.get("SET", "a")
LV = int(os.environ.get("LV", "1"))
CELL, GROUND, TILT = (64, 48), (32.0, 47.0), 0.25
TICK, FRAMES = 10, 8
CHEST = [0, 0, 1, 1, 1, 1, 0, 0]
HEAD = [0, 0, 0, 1, 1, 1, 1, 0]
LATE = [1, 0, 0, 0, 0, 1, 1, 1]

BONES, PARTS, WELD, ONLY, SPOTS = [("root", None, (0, 0, 0), (0, 0, 2))], [], {}, {}, {}


def sub(a, b):
    return tuple(p - q for p, q in zip(a, b))


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def unit(a):
    n = math.sqrt(sum(c * c for c in a)) or 1
    return tuple(c / n for c in a)


def smooth(pts, n=4):
    """a catmull rom line through the points, n steps a piece"""
    out = []
    for k in range(len(pts) - 1):
        p0, p1, p2, p3 = pts[max(k - 1, 0)], pts[k], pts[k + 1], pts[min(k + 2, len(pts) - 1)]
        for j in range(n):
            t = j / n
            out.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t +
                                    (3 * b - a - 3 * c + d) * t ** 3)
                             for a, b, c, d in zip(p0, p1, p2, p3)))
    return out + [tuple(pts[-1])]


class Draw:
    def __init__(self, facing, i):
        self.facing, self.i = facing, i

    def at(self, p):
        x, y, near = p[0] - GROUND[0], p[1], p[2] if len(p) > 2 else 0
        z = GROUND[1] - y + near * TILT
        return (x, -near, z) if self.facing == "down" else (-near, -x, z)

    def put(self, name, shape, mat, weld, shade=None):
        facing, i = self.facing, self.i
        name += f"@{facing}{i}"
        ONLY[name] = (facing, i)
        PARTS.append((name, "root", shape, (1, 1, 1), (0, 0, 0), (0, 0, 0), "set_dragon_" + mat,
                      self.at(shade) if shade else None))
        WELD[name] = weld

    def tube(self, name, pts, mat, weld="body", shade=None, n=4):
        """a round limb: points (x, y, near, radius), a smooth line through them"""
        line = smooth(pts, n) if n > 1 else pts
        at, radii = [self.at(p) for p in line], [max(p[3], 0.12) for p in line]

        def shape(bm):
            rings = []
            for i, p in enumerate(at):
                t = unit(sub(at[min(i + 1, len(at) - 1)], at[max(i - 1, 0)]))
                u = unit(cross(t, (0, 0, 1)) if abs(t[2]) < 0.95 else cross(t, (0, 1, 0)))
                v = cross(u, t)
                rings.append([bm.verts.new(tuple(
                    p[c] + radii[i] * (u[c] * math.cos(a) + v[c] * math.sin(a)) for c in range(3)))
                    for a in (2 * math.pi * k / 14 for k in range(14))])
            for a, c in zip(rings, rings[1:]):
                for k in range(14):
                    bm.faces.new((a[k], a[(k + 1) % 14], c[(k + 1) % 14], c[k]))
            bm.faces.new(rings[0][::-1])
            bm.faces.new(rings[-1])
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            for f in bm.faces:
                f.smooth = True
        self.put(name, shape, mat, weld, shade)

    def poly(self, name, pts, mat, near=0, weld="body"):
        """a flat sheet turned to the viewer"""
        area = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(pts, pts[1:] + pts[:1]))
        pts = pts if area < 0 else pts[::-1]
        ps = [self.at((p[0], p[1], p[2] if len(p) > 2 else near)) for p in pts]
        self.put(name, lambda bm: bm.faces.new([bm.verts.new(p) for p in ps]), mat, weld)

    def mark(self, key, x, y):
        SPOTS.setdefault(key, {})[(self.facing, self.i)] = self.at((x, y, 0))


CX = 31.5
# side: the trunk's line hip, mid, chest, neck, throat (x, y, radius), legs at hind and fore;
# front: the
# shoulders wide px off the middle, elbow and foot; top is the row of the shoulders' middle in both
BASE = dict(
    hide="hide", far="far", leg=0.84, up=26.0, head_r=(38, 17), head_d=(23, 17),
    hip=(22, 26.6, 4.8), mid=(27, 27.8, 4.4), chest=(33, 26.8, 6.0), neck=(38.6, 22.4, 4.4),
    throat=(43, 24.4, 3.8),
    tail=[(18, 26, 4.2), (14.6, 27.2, 3.2), (11.8, 31, 2.4), (9, 33.8, 1.8), (6.4, 32.2, 1.2),
          (5.2, 27.4, 0.2)],
    fore=34, hind=21.5,
    wide=9, elbow=12.6, foot=11, hump=5.6,
    front_tail=[(36, 32, -14, 3), (45, 38, -15, 2.4), (50, 36, -15, 1.7), (52, 30, -15, 0.3)],
)
SPEC = {k: dict(BASE) for k in "abcde"}
MORE = {
    "a3": dict(hide="char", leg=0.9, tail_hide="hide"),
    "b1": dict(hide="night", leg=0.78, up=25.6, hump=5, wide=7.8, elbow=11, foot=10,
               head_d=(23, 15), head_r=(38, 16), neck=(38.4, 20.6, 4.2), throat=(42.6, 22.6, 3.8),
               chest=(33, 25.4, 6), hip=(20, 27.6, 4.6), mid=(26, 28.4, 3.8), hind=19.5,
               tail=[(16.4, 27.6, 3.8), (13.8, 31, 3), (12, 36, 2.1), (11, 41, 1.3),
                     (14, 43.4, 0.2)],
               front_tail=[(35, 32, -14, 2.6), (44, 39, -15, 2), (49, 40, -15, 1.4),
                           (52, 36, -15, 0.3)]),
    "b3": dict(hide="black"),
    "c1": dict(back=39.4, hide="clay", leg=0.92, up=31, hump=6, wide=10, elbow=14.6, foot=13,
               head_d=(23, 21), head_r=(37, 26), hip=(20, 31.4, 5.2), mid=(26, 32, 5.2),
               chest=(33, 31, 6.2), neck=(38, 30.4, 5), throat=(42, 32, 4.4), hind=19.5,
               tail=[(16.4, 31.4, 4.4), (13, 34.6, 3.6), (10.6, 39, 2.6), (8, 42.6, 1.6),
                     (5, 44, 0.3)],
               front_tail=[(38, 36, -14, 3.4), (47, 40, -15, 2.8), (51.6, 38, -15, 2),
                           (53, 33, -15, 0.3)]),
    "c3": dict(hide="clay_dark"),
    "d1": dict(hide="plum", leg=0.9, up=25.4, hump=6.6, wide=9.6, elbow=12.8, foot=11,
               head_d=(23, 18), head_r=(38, 18), hip=(22, 27, 5), mid=(27, 28, 5),
               chest=(33, 26.4, 6.8), neck=(38.4, 22.6, 5), throat=(43, 25.4, 4.2),
               front_tail=[(36, 33, -14, 3), (45, 39.6, -15, 2.6), (51, 38, -15, 1.9),
                           (54, 30, -15, 0.3)]),
    "d2": dict(front_tail=BASE["front_tail"]),
    "d3": dict(hide="plum_dark", tail_hide="plum"),
    "e1": dict(hide="storm", leg=0.74, up=26.4, hump=5, wide=7.4, elbow=10.4, foot=9,
               head_d=(23, 15), head_r=(38, 15), hip=(22, 27, 4.4), mid=(27, 28, 4),
               chest=(33, 26.8, 5.6), neck=(38.6, 21, 3.8), throat=(43, 21.6, 3.4),
               front_tail=[(35, 33, -14, 2.6), (44, 40, -15, 2), (50, 39, -15, 1.5),
                           (54, 32, -15, 0.3)]),
    "e3": dict(hide="storm_dark"),
}


def leg_side(d, b, name, x, y, near, mat, fore, lift):
    k = b["leg"] * (1 if near > 0 else 0.8)
    if fore:
        pts = [(x, y - lift, near, 5.0 * k), (x - 2.2, y + 7, near, 3.4 * k), (x + 0.6, 40.5, near,
                                                                               2.2 * k),
               (x + 0.6, 45.0, near, 2.0 * k)]
    else:
        pts = [(x, y, near, 5.0 * k), (x + 2.8, y + 6, near, 3.5 * k), (x - 2.2, 40.4, near,
                                                                        1.8 * k),
               (x - 0.6, 45.0, near, 1.8 * k)]
    d.tube(name, pts, mat)
    x = math.floor(pts[-1][0]) + 0.5
    d.tube(name + "paw", [(x - 0.4, 44.4, near + 1, 1.9), (x + 2.6, 44.8, near + 1, 1.7)], mat, n=1)


def side(d, i, b):
    up, hd, late, hide = CHEST[i], HEAD[i], LATE[i], b["hide"] + "_side"
    hip, mid, chest, neck, thr = (b[k] for k in ("hip", "mid", "chest", "neck", "throat"))
    d.tube("trunk", [(hip[0] - 4, hip[1] + 0.6, 0, hip[2] * 0.7), (*hip[:2], 0, hip[2]),
                     (mid[0], mid[1], 0, mid[2]), (chest[0], chest[1] - up, 0, chest[2]),
                     (neck[0], neck[1] - up, 0, neck[2]), (thr[0], thr[1] - hd, 0, thr[2])],
                     hide)
    d.tube("breast", [(neck[0] + 0.6, neck[1] + 2 - up, 2, neck[2] * 0.9),
                      (chest[0] + 4.6, chest[1] + 4.6 - up, 2, chest[2] * 0.76),
                      (chest[0] + 2, chest[1] + 5.4 - up, 2, chest[2] * 0.7)], hide)
    t = b["tail"]
    d.tube("tail", [(p[0], p[1] - (late if k > 1 else 0), 0, p[2]) for k, p in enumerate(t)],
           hide)
    leg_side(d, b, "farhind", b["hind"] + 7, hip[1] + 1, -6, b["far"], False, 0)
    leg_side(d, b, "farfore", b["fore"] + 5.5, chest[1] + 6, -6, b["far"], True, up)
    leg_side(d, b, "hind", b["hind"], hip[1] + 1, 7, hide, False, 0)
    leg_side(d, b, "fore", b["fore"], chest[1] + 2, 8, hide, True, up)
    d.mark("head", b["head_r"][0], b["head_r"][1] - hd)
    d.mark("trunk", 0, -up)
    d.mark("hip", 0, 0)


def front(d, i, b):
    up, hd, late = CHEST[i], HEAD[i], LATE[i]
    w, y, k, e, f = b["wide"], b["up"], b["leg"], b["elbow"], b["foot"]
    d.tube("trunk", [(CX, y + 3, -16, 5), (CX, y - 0.4 - up, -8, b["hump"] + 1.4), (CX, y + 3 - up,
                                                                                    0,
                                                                                    b["hump"] + 1),
                     (CX, min(y + 9, 37) - up, 2, 6 if y < 29 else 5), (CX, min(y + 14, 38), 0,
                                                                        4 if y < 29 else 3)],
                                                                        b["hide"], shade=(CX,
                                                                                          y + 8,
                                                                                          -8))
    t = b["front_tail"]
    d.tube("tail", [(p[0], p[1] - (late if j > 1 else 0), p[2], p[3]) for j, p in enumerate(t)],
           b.get("tail_hide", b["hide"]))
    for s in (-1, 1):
        d.tube(f"hind{s}", [(CX + 4 * s, y + 6, -9, 4), (CX + 5.5 * s, 38, -9, 2.8), (CX + 5.5 * s,
                                                                                      b.get("back",
                                                                                            42),
                                                                                            -9,
                                                                                            2.2)],
               b["far"])
        d.tube(f"fore{s}", [(CX + (w - 1.4) * s, y - 5 - up, -3, 2.6 * k), (CX + w * s, y - 1 - up,
                                                                            0, 5.2 * k),
                            (CX + e * s, y + 7, 1, 4.0 * k), (CX + (f - 0.6) * s, 40, 1, 2.6 * k),
                            (CX + f * s, 43.6, 1, 2.7 * k), (CX + f * s, 44.8, 1, 2.9 * k)],
                            b["hide"])
    d.mark("head", b["head_d"][0], b["head_d"][1] - hd)
    d.mark("trunk", 0, -up)
    d.mark("hip", 0, 0)


for lv in range(1, LV + 1):
    SPEC[S].update(MORE.get(f"{S}{lv}", {}))
for facing in ("down", "right"):
    for i in range(FRAMES):
        (side if facing == "right" else front)(Draw(facing, i), i, SPEC[S])
for key in SPOTS:
    BONES.append((key, "root", (0, 0, 0), (0, 0, 2)))

ACTIONS = {"down": [], "right": []}
START = {"down": 0, "right": 200}
for facing, start in START.items():
    for frame in range(FRAMES + 1):
        ACTIONS[facing].append((start + frame * TICK, {
            key: ("loc", *spots[(facing, frame % FRAMES)]) for key, spots in SPOTS.items()}))


def shown(facing):
    return [[n for n, when in ONLY.items() if when != (facing, i)] + [""] for i in range(FRAMES)]


SHOTS = [(f"idle_{f}", f, f, [START[f] + i * TICK for i in range(FRAMES)],
          shown(f)) for f in ("down", "right")]
MARKS = {key: key for key in SPOTS}
