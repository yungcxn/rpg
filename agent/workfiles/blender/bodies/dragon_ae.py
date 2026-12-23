# three dragons, SET a sickle, b spearback, d gate; LV 1 2 3.
# every set is a skeleton of its own in (s, f, h) px: s sideways (+ is the screen's right facing
# down), f forward, h over the ground; one set of points for both facings, posed frame by frame.
# heads are drawn grids (scratch/bodies/dragon_ae/heads.txt) laid on the mark "head".

import math
import os

import bmesh

S = os.environ.get("SET", "a")
LV = int(os.environ.get("LV", "1"))
CELL, GROUND, TILT = (64, 48), (32.0, 47.0), 0.25
TICK, FRAMES = 10, 8

BONES, PARTS, WELD, ONLY, SPOTS = [("root", None, (0, 0, 0), (0, 0, 2))], [], {}, {}, {}


def sub(a, b):
    return tuple(p - q for p, q in zip(a, b))


def mix(a, b, t):
    return tuple(p + (q - p) * t for p, q in zip(a, b))


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def unit(a):
    n = math.sqrt(sum(c * c for c in a)) or 1
    return tuple(c / n for c in a)


def smooth(pts, n=5):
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
        self.facing, self.i, self.down = facing, i, facing == "down"

    def put(self, name, shape, mat, weld, shade=None):
        name += f"@{self.facing}{self.i}"
        ONLY[name] = (self.facing, self.i)
        PARTS.append((name, "root", shape, (1, 1, 1), (0, 0, 0), (0, 0, 0),
                      "set_dragon_ae_" + mat, at(shade) if shade else None))
        WELD[name] = weld

    def sole(self, s, f, r):
        """the height that puts a foot of radius r on row 46"""
        return r + (f if self.down else -s) * TILT

    def tube(self, name, pts, mat, weld="body", shade=None, n=5, wide=1.0):
        """a limb: points (s, f, h, radius), a smooth line through them; wide: flat across s"""
        line = smooth(pts, n) if n > 1 else pts
        ps, radii = [at(p) for p in line], [max(p[3], 0.1) for p in line]

        def shape(bm):
            rings = []
            for i, p in enumerate(ps):
                t = unit(sub(ps[min(i + 1, len(ps) - 1)], ps[max(i - 1, 0)]))
                u = unit(cross(t, (0, 0, 1)) if abs(t[2]) < 0.95 else cross(t, (0, 1, 0)))
                v = cross(u, t)
                ring = []
                for a in (2 * math.pi * k / 14 for k in range(14)):
                    q = [radii[i] * (u[c] * math.cos(a) + v[c] * math.sin(a)) for c in range(3)]
                    ring.append(bm.verts.new((p[0] + q[0] * wide, p[1] + q[1], p[2] + q[2])))
                rings.append(ring)
            for a, c in zip(rings, rings[1:]):
                for k in range(14):
                    bm.faces.new((a[k], a[(k + 1) % 14], c[(k + 1) % 14], c[k]))
            bm.faces.new(rings[0][::-1])
            bm.faces.new(rings[-1])
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            if bm.calc_volume(signed=True) < 0:
                bmesh.ops.reverse_faces(bm, faces=bm.faces)
            for f in bm.faces:
                f.smooth = True
        self.put(name, shape, mat, weld, shade)

    def poly(self, name, pts, mat, weld="body"):
        """a flat sheet through points (s, f, h)"""
        ps = [at(p) for p in pts]
        self.put(name, lambda bm: bm.faces.new([bm.verts.new(p) for p in ps]), mat, weld)

    def spot(self, key, x, y):
        """a mark at cell px x, y"""
        z = GROUND[1] - y
        SPOTS.setdefault(key, {})[(self.facing, self.i)] = (
            (x - GROUND[0], 0, z) if self.down else (0, -(x - GROUND[0]), z))

    def wing(self, name, arm, ends, last, tones, bone, cut=0.3, over=0.0, r=(1.0, 0.6),
             weld="wing", arm_mat=None, skip=0, nail=None, root=0.62):
        """arm: points to the wrist; ends: finger tips; last: where the skin meets the body;
        cut: how deep the hem hangs in between; over: px a finger stands past its skin"""
        wrist = arm[-1][:3]
        back = lambda p: (p[0], p[1] - 0.7, p[2])
        for k, e in enumerate(ends):
            tip = mix(wrist, e, 1 + over / max(math.dist(wrist, e), 1))
            bow = mix(wrist, e, 0.5)
            out = unit(sub(e, wrist))
            bow = (bow[0] + out[2] * -0.6 * (1 if e[0] < 0 else -1), bow[1], bow[2] + 0.6)
            if nail:
                self.tube(f"{name}n{k}", [(*mix(wrist, e, root), r[1] * 0.9), (*e, max(r[1], 0.8)),
                                          (*tip, 0.3)], nail, weld, n=1)
            if k >= skip:
                self.tube(f"{name}f{k}", [(*wrist, r[0]), (*bow, r[0] * 0.9), (*e, r[1]),
                                          (*tip, 0.2 if over else r[1])], bone, weld, n=3)
        rim = list(ends) + [last]
        for k, (a, b) in enumerate(zip(rim, rim[1:])):
            pull = mix(mix(a, b, 0.5), wrist, cut * 2)
            hem = [mix(mix(a, pull, t), mix(pull, b, t), t) for t in (0.0, 0.2, 0.4, 0.6, 0.8, 1)]
            pts = [wrist] + hem
            if k == len(rim) - 2:
                pts += [p[:3] for p in arm[:-1]]
            self.poly(f"{name}p{k}", [back(p) for p in pts], tones[k % len(tones)], weld)
        self.tube(f"{name}arm", arm, arm_mat or bone, weld)


def at(p):
    return (p[0], -p[1], p[2])


def pair(d, far=False):
    """the two sides: sign, is it the far one"""
    return [(s, not d.down and s > 0) for s in (1, -1)]


def claws(d, name, s, f, r, mat, n=3, long=2.0, wide=1.0):
    for k in range(n):
        o = (k - (n - 1) / 2) * wide
        z = d.sole(s + o, f, 0.7)
        d.tube(f"{name}{k}", [(s + o, f, z + 0.6, 0.7), (s + o, f + long * (0.6 if d.down else 1),
                                                         z, 0.5)], mat, "foot", n=1)


def sickle(d, i):
    b = [0, 0, 1, 1, 1, 1, 0, 0][i]
    w = [0, 0, 0, -1, -1, -1, 0, 0][i]
    t = [0, 0, 0, 0, -1, -1, -1, 0][i]
    y = [0, 0, 0, 1, 1, 1, 1, 0][i]
    d.tube("trunk", [(0, -7, 15, 2.6), (0, -3, 17, 4), (0, 2, 19 + b, 4.8), (0, 5, 21 + b, 4.2),
                     (0, 7, 22 + b, 2.8)], "red")
    if d.down:
        d.tube("tail", [(0, -7, 15, 2.6), (6, -10, 9, 2.2), (12, -12, 4, 1.7), (17, -12, 3, 1.2),
                        (21 + y * 0.6, -12, 6, 0.3)], "red_far")
        d.tube("neck", [(0, 5, 21 + b, 3.2), (-3.4, 8, 25, 2.5), (-4.4, 9, 29, 2.3),
                        (-1, 9, 33, 2.2)], "red_far", "neck")
        d.tube("scales", [(-3.6, 12, 22.6 + b, 0.8), (-5, 12, 25.4, 0.8), (-5.2, 12, 28.4, 0.5)],
               "flat_red", "neck")
    else:
        d.tube("tail", [(0, -5, 15, 3), (0, -10, 9, 2.5), (0, -16, 4.4, 1.9),
                        (0, -23, 3.4 + y * 0.4, 1.4), (0, -29, 7 + y, 0.3)], "red")
        d.tube("neck", [(0, 4, 21 + b, 3.6), (0, 9.4, 23.4 + b, 2.8), (0, 11, 28, 2.4),
                        (0, 11, 32, 2.2)], "red")
    for sd, far in pair(d):
        hide = "red_far" if far else "red_limb"
        leg = 3 if d.down else 1.5 * -sd
        fs, ff = 6.4 * sd, 1 if d.down else 1 + 2.4 * sd
        d.tube(f"leg{sd}", [(3.4 * sd, -2, 16, 3.2), (6.2 * sd, ff + 2.4, 11, 2.5),
                            (5.6 * sd, ff - 3.4, 6 + d.sole(fs, 0, 0), 1.2),
                            (fs, ff, d.sole(fs, ff, 1.2), 1.4)], hide, "leg" + str(sd))
        claws(d, f"claw{sd}", fs, ff + 1, 1, "bone", 3, 2.2, 1.7 if d.down else 1)
        k = 1 if d.down else 1.7
        ends = [(25 * sd, -3 * k, 10 + t), (18.5 * sd, -7 * k, 6.5 + t), (12 * sd, -9 * k, 10 + t)]
        arm = [(4 * sd, 4, 23 + b, 2.2), (12 * sd, -1, 21 + b, 1.9), (21 * sd, 3, 31 + w, 1.5)]
        if not d.down:
            x, z = (-11.4, 3.4) if far else (0, 0)
            arm = [(5 * sd, 4, 20 + b, 0.8), (5 * sd, 2.6, 21 + b, 2.6),
                   (9 * sd, -2 + x * 0.4, 21.6 + b + z, 2.1),
                   (11 * sd, -6 + x, 26.4 + w + z * 1.18, 1.6)]
            ends = [(11 * sd, -23 + x * 0.36, 24 + t + z), (10 * sd, -22 + x * 0.36, 16.6 + t + z),
                    (9 * sd, -15 + x * 0.6, 12.4 + t + z)]
        tones = ["flat_wine"]
        d.wing(f"wing{sd}", arm, ends, (3 * sd, -5, 15), tones, "flat_ink" if far else hide,
               (0.12, 0.3 if d.down else 0.38, 0.42)[LV - 1],
               (0, 0 if d.down else 2, 2.5)[LV - 1], (0.5, 0.4) if far else (1.0, 0.6),
               arm_mat=hide, weld=f"wing{sd}",
               nail="flat_wine" if far and LV > 1 else None)
        ws, wf, wh = arm[-1][:3]
        hook = [[(0, 0, 0, 1.4), (1.4, 0.4, 2.6, 1.1), (1.2, 1, 5.4, 0.2)],
                [(0, 0, 0, 1.7), (3, 0.5, 2.8, 1.6), (2.2, 1, 5.6, 1.3), (-3, 1.4, 6.4, 0.2)],
                [(0, 0, -1, 1.8), (4.4, 0.6, 1.4, 1.9), (4.4, 1.2, 5.4, 1.6), (0, 1.6, 6.8, 1.2),
                 (-6.4 if d.down else -5, 2, 5, 0.2 if d.down else 0.7)]][LV - 1]
        q = 1 if d.down else 0
        d.tube(f"hook{sd}", [(ws + p[0] * sd * q, wf + p[1] * q + p[0] * (1 - q), wh + p[2], p[3])
                             for p in hook], "bone", f"hook{sd}")
    d.spot("head", 32, 17 - y) if d.down else d.spot("head", 43, 15 - y)


def gate(d, i):
    b = [0, 1, 1, 1, 1, 0, 0, 0][i]
    y = [0, 0, 1, 1, 1, 1, 0, 0][i]
    w = [0, 0, 1, 1, 1, 0, 0, 0][i]
    t = [0, 0, 0, 0, 1, 1, 1, 0][i]
    c = 0 if d.down else -1
    d.tube("trunk", [(0, -13 + c, 19, 3.4), (0, -6 + c, 20.4, 3.2), (0, 2 + c, 20 + b, 4.6),
                     (0, 7 + c, 21 + b, 4.4), (0, 9 + c, 23 + b, 3.2)], "navy")
    if d.down:
        d.tube("tail", [(2, -12, 18, 2), (9, -14, 8, 1.7), (14, -14, 3, 1.5),
                        (19 + y * 0.6, -14, 3.4, 0.9)], "navy_far")
        z = (2.6, 3, 4.4)[LV - 1]
        blade = ((-0.6, -0.7), (-0.2, 0), (-0.6, 0.8), (1.3, 0.6))
        d.poly("barb", [(19 + p * z, -14, 3.6 + y * 0.4 + q * z) for p, q in blade], "flat_sand")
    else:
        d.tube("tail", [(0, -13 + c, 19.4, 2.6), (0, -18 + c, 15, 2), (0, -20 + c, 8, 1.5),
                        (0, -23 + c, 5, 1.2), (0, -25.6 + c, 8 + y * 0.5, 0.9)], "navy")
        z = (3, 4.2, 6)[LV - 1]
        d.poly("barb", [(0, -25.6 + c + p * z * 0.5, 7 + y * 0.5 + q * z)
                        for p, q in ((-1, 0), (0, 0.4), (1, 0), (-0.4, 1.5))], "flat_sand")
        d.tube("neck", [(0, 5 + c, 22 + b, 4.2), (0, 9.4 + c, 27 + b * 0.5, 3.2),
                        (0, 11.4 + c, 33, 2.7), (0, 14.4 + c, 36, 2.3)], "navy")
        z = (0, 2.4, 3.6)[LV - 1]
        for k, (f, h) in enumerate(((6.4, 28), (8.4, 33)) if z else ()):
            h += b * (0.5, 0)[k]
            d.tube(f"spine{k}", [(0, f + c + 1, h - 0.6, 1.3), (0, f + c - z, h + z * 0.4, 0.3)],
                   "bone_dim", f"spine{k}", n=1)
    for sd, far in pair(d):
        hide = "navy_far" if far else "navy_limb"
        for part, f0, s0, h0, r0 in (("hind", -12, 7.4 if d.down else 5.6, 18, 3),
                                     ("fore", 5, 5, 19 + b, 2.7)):
            f1 = f0 + c + (0 if d.down else 2.4 * sd + 1)
            bend = -2.6 if part == "hind" else 0.6
            fs = (s0 + 0.6) * sd
            dark = "navy_far" if d.down and part == "hind" else hide
            d.tube(f"{part}{sd}", [((s0 - 2) * sd, f0 + c, h0, r0), (s0 * sd, f1 - bend * 0.5, 11,
                                                                   r0 * 0.72),
                                   (fs, f1 + bend, 6 + d.sole(fs, f1, 0), 1.5),
                                   (fs, f1, d.sole(fs, f1, 1.3), 1.5)], dark, part + str(sd))
            if part == "fore" or not d.down:
                claws(d, f"{part}claw{sd}", fs, f1 + 1, 1, "bone", 3, 1.8)
        if d.down:
            arm = [(2 * sd, -1, 22 + b, 2.4), (8 * sd, -3, 29 + b, 1.8), (12 * sd, -4, 35 - w, 1.5)]
            ends = [(22 * sd, -9, 38.4 - t), (26 * sd, -10, 29 - t), (22.6 * sd, -11, 20 - t),
                    (14 * sd, -11, 15 - t)]
            last = (4 * sd, -6, 18)
        else:
            o, k = (0 if sd < 0 else (3, 1, 0)[LV - 1]), (0, 1, 2)[LV - 1]
            arm = [(4 * sd, 2 + c - k * 0.6, 25 + b, 2.2), (6 * sd, -1 + c + o - k, 30 + b, 1.7),
                   (7 * sd, -3 + c + o - k, 35 - w, 1.5)]
            ends = [(8 * sd, -13 + c + o, 40 - t), (8 * sd, -19 + c + o, 32 - t),
                    (8 * sd, -19 + c + o, 23 - t), (7 * sd, -12 + c + o, 17 - t)]
            if LV == 3:
                ends = [(8 * sd, -16 + c + o, 40 - t), (8 * sd, -22 + c + o, 33 - t),
                        (8 * sd, -21.6 + c + o, 25.4 - t), (7 * sd, -12 + c + o, 19.6 - t)]
            if far and LV > 1:
                ends = [(8 * sd, -(0, 12, 15)[LV - 1] + c, 38.6 - t),
                        (8 * sd, -(0, 17, 18)[LV - 1] + c, 32 - t)]
            last = (4 * sd, -8 + c, 20)
        tones = ["flat_rust", "flat_orange"] if sd < 0 or d.down else ["flat_wine", "flat_rust"]
        d.wing(f"wing{sd}", arm, ends, last, tones, "flat_rust" if far and LV > 1 else "bone_dim",
               (0.12, 0.19, 0.29 if d.down else 0.27)[LV - 1],
               (0, 3 if d.down else 4.6, 4 if d.down else 5.4)[LV - 1],
               (1.0 if d.down or LV < 3 else 0.8, 0.6), arm_mat=hide, weld=f"wing{sd}")
        if LV > 1:
            z, (ws, wf, wh) = (0, 1, 1.7)[LV - 1], arm[-1][:3]
            q = (-1.6 * sd, 0) if d.down else (0, 2)
            d.tube(f"thumb{sd}", [(ws, wf, wh, 1.4),
                                  (ws + q[0] * z, wf + q[1] * z, wh + 2.4 * z, 1),
                                  (ws + q[0] * z * 0.6, wf + q[1] * z * 0.6, wh + 4 * z, 0.2)],
                   "bone", f"wing{sd}")
    d.spot("head", 32, 16 - y) if d.down else d.spot("head", 47 + c, 12 - y)


def spearback(d, i):
    b = [0, 1, 1, 1, 0, 0, 0, 0][i], [0, 0, 0, 0, 1, 1, 1, 0][i]
    y = [0, 0, 0, 1, 1, 1, 0, 0][i]
    t = [0, 0, 1, 1, 1, 0, 0, 0][i]
    c = 0 if d.down else -2
    up = max(b)
    d.tube("trunk", [(0, -13 + c, 11, 2.8), (0, -8 + c, 15, 3.8), (0, 0 + c, 22 + up, 4.8),
                     (0, 5 + c, 22.6 + up, 4)], "purple")
    ends = (((23.4, 14), (25.4, 23), (20.6, 34)), ((25.6, 13.6), (27, 23), (22.4, 34.4)),
            ((24, 9), (26.6, 16.6), (26.6, 25.6), (22.6, 34.6)))[LV - 1]
    side = (((-14, 14), (-17.6, 23), (-13, 34)), ((-17, 13.6), (-21, 23), (-15, 34.4)),
            ((-17.6, 13.6), (-21, 20), (-21.6, 27.6), (-16.4, 34.6)))[LV - 1]
    for sd, far in pair(d):
        hide = "purple_far" if far else "purple_limb"
        m = b[0] if sd < 0 else b[1]
        if d.down:
            arm = [(3 * sd, 3, 20 + m, 3), (11 * sd, -2, 29 + m, 2.3), (14.4 * sd, 4, 13, 1.8),
                   (15 * sd, 7, d.sole(0, 7, 1.5), 1.7)]
            start = (15.4 * sd, 3, 8)
            tips = [(s * sd, -9, h - 2 + 0.8 * t) for s, h in ends]
        else:
            q = 2.2 * sd + c
            arm = [(5 * sd, 3 + c, 22 + m, 3.2), (8 * sd, -4 + q, 29 + m, 2.2),
                   (9 * sd, 3 + q, 12, 1.7), (9 * sd, 6 + q, d.sole(9 * sd, 0, 1.5), 1.6)]
            start = (9.5 * sd, 2 + q, 10)
            tips = [(9.5 * sd, f + q, h - 1 + 0.8 * t) for f, h in side]
        ks, kf = arm[-1][0], arm[-1][1]
        d.tube(f"arm{sd}", arm, hide, f"arm{sd}")
        claws(d, f"knuckle{sd}", ks, kf + 1, 1, "snowy", 3, (1.6, 2.4, 2.8)[LV - 1],
              1.5 if d.down else 1)
        fs, ff = (7.6 if d.down else 5.4) * sd, (-9 if d.down else -11 + c + 1.6 * sd)
        d.tube(f"leg{sd}", [(3 * sd, -10 + c, 13 if d.down else 12, 2.4 if d.down else 3),
                            (fs + 0.8 * sd, ff + 3, 8, 1.7 if d.down else 2),
                            (fs, ff, d.sole(fs, ff, 1.3), 1.4)], "purple_far" if d.down else hide,
               f"leg{sd}")
        elbow = (arm[1][0], arm[1][1] - 2, arm[1][2])
        d.wing(f"fan{sd}", [start + (1.0,), mix(start, (*tips[0][:2], tips[0][2]), 0.02) + (1.0,)],
               tips, elbow, ["flat_wine"],
               "flat_ink" if far else "purple_limb", (0.08, 0.16, 0.28)[LV - 1],
               (1.4, 3, 4.4)[LV - 1], (0.5, 0.4) if far else (1.1, 0.7), f"fan{sd}",
               nail="flat_wine" if far else "flat_snow",
               root=0.6 if far else (0.94, 0.84, 0.78)[LV - 1])
    if d.down:
        d.tube("neck", [(0, 4, 23 + up, 4.4), (0, 10, 22, 3.6), (0, 14, 18, 3)], "purple_limb",
               "neck")
        d.tube("tail", [(0, -14, 10, 2.2), (8, -15, 4, 1.7), (12, -15, 2, 1.2),
                        (15 + y * 0.6, -15, 3, 0.3)], "purple_far")
    else:
        d.tube("neck", [(0, 3 + c, 23 + up, 4.6), (0, 10 + c, 22, 3.6), (0, 16 + c, 18, 3)],
               "purple")
        d.tube("tail", [(0, -12 + c, 11, 2.6), (0, -17 + c, 7, 1.9), (0, -22 + c, 5, 1.2),
                        (0, -26 + c, 6 + y * 0.6, 0.3)], "purple")
    for k, (f, h) in enumerate(() if d.down else ((-6, 20), (-1, 26), (4.6, 27.6))):
        d.tube(f"plate{k}", [(0, f + c, h + up, 1.7), (0, f + c - 1.6, h + up + 3, 0.3)],
               "purple_far", f"plate{k}", n=1)
    d.spot("head", 32, 30 + y) if d.down else d.spot("head", 48, 26 + y)


BUILD = {"a": sickle, "b": spearback, "d": gate}
for facing in ("down", "right"):
    for i in range(FRAMES):
        BUILD[S](Draw(facing, i), i)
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
