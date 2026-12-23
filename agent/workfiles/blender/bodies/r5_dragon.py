# one wyvern that walks on its folded wings (spearback of dragon_ae, its level 3), five roads of colour
# and of growing old: SET a violet elder, b ember, c bone winter, d storm, e rust king; LV 1 2 3.
# a skeleton a level in (s, f, h) px: s sideways (+ is the screen's right facing down), f forward,
# h over the ground; what a set changes stands in SETS. the heads are drawn grids
# (scratch/bodies/r5_dragon/heads.txt) laid on the mark "head".

import math
import os

import bmesh

S = os.environ.get("SET", "a")
LV = int(os.environ.get("LV", "3"))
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
                      "set_r5_dragon_" + mat, at(shade) if shade else None))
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


# shoulder, elbow, wrist (s, f, h, radius), knuckle (s, f, radius); d facing down, r facing right
FORM = {
    1: dict(d=((2.6, 3, 15.5, 2.3), (8.2, -2, 21.5, 1.8), (10, 3, 9, 1.4), (10.6, 5, 1.4)),
            r=((4, 1, 15.5, 2.4), (6, -4, 21.5, 1.8), (6.6, 1.4, 9, 1.4), (6.6, 3, 1.4)),
            trunk=((0, -9, 9, 2), (0, -5, 11.4, 2.9), (0, 0, 15.6, 3.6), (0, 4, 16, 3)),
            neck=((0, 1.4, 16.4, 3.5), (0, 5, 19.2, 2.9), (0, 8.4, 19.4, 2.4), (0, 10.6, 17, 2.2)),
            front=((0, 3, 17, 3.2), (0, 8, 18.4, 2.7), (0, 11, 15, 2.2)),
            leg=(4.6, -7, 1.7, 1.3), tail=(8, 13, 12, 18), head=(32, 32, 38.6, 28), claw=1.6),
    2: dict(d=((3, 3, 19, 2.8), (10, -2, 26, 2.2), (12.6, 4, 11, 1.7), (13.4, 6, 1.7)),
            r=((4.6, 1, 19, 3), (7, -5, 26, 2.2), (8, 1.4, 11, 1.7), (8, 4, 1.6)),
            trunk=((0, -11, 10.6, 2.4), (0, -6.4, 13.6, 3.4), (0, 0, 19, 4.3), (0, 4.6, 19.6, 3.6)),
            neck=((0, 1.4, 20, 4.4), (0, 6, 23.6, 3.7), (0, 10.4, 24, 3), (0, 13, 21, 2.7)),
            front=((0, 3, 21, 4), (0, 9, 23, 3.3), (0, 13, 19, 2.7)),
            leg=(6, -8, 2.1, 1.4), tail=(10, 16.6, 15, 23), head=(32, 29, 42.6, 24), claw=2.1),
    3: dict(d=((3.6, 3, 22, 3.4), (12, -2, 30.4, 2.6), (15, 4, 13, 2), (16, 7, 2)),
            r=((5, 1, 22.6, 3.6), (8, -6, 30, 2.6), (9, 1.4, 12.6, 2), (9, 4.6, 1.8)),
            trunk=((0, -13, 12, 2.9), (0, -8, 15.6, 4), (0, 0, 22.4, 5), (0, 5, 23, 4.2)),
            neck=((0, 1.4, 23.6, 5.4), (0, 7, 28, 4.5), (0, 12, 28.4, 3.6), (0, 15, 25, 3.2)),
            front=((0, 3, 24.6, 5), (0, 10, 27.4, 4), (0, 15, 23, 3.2)),
            leg=(7.6, -9, 2.5, 1.6), tail=(12, 20, 18, 27), head=(32, 26, 44.6, 20), claw=2.7),
}
# finger tips from the lowest to the highest: (s, h) facing down, (f, h) facing right
SETS = {
    "a": dict(skin=(("wine",),) * 3, spar=("purple",) * 3, cut=(0.14, 0.2, 0.24),
              d=(((18.5, 8), (20, 15), (16.5, 27)), ((23, 9), (25, 18), (20.5, 33)),
                 ((25, 8), (29.2, 15.6), (28.4, 27), (22.6, 39))),
              r=(((-12, 7), (-16, 14), (-12, 27)), ((-15, 9), (-20, 18), (-15, 33.6)),
                 ((-17, 8), (-24, 15), (-24, 27), (-17, 39)))),
    "b": dict(skin=(("ink",), ("ink",), ("red", "orange")), spar=("wine", "orange", "wine"), cut=(0.08, 0.1, 0.12),
              d=(((17.5, 6), (20, 14.6), (15.5, 26)), ((21, 7), (25, 16.6), (24, 26.6), (17.5, 33)),
                 ((24, 9), (29, 18), (28.6, 28), (21, 37))),
              r=(((-12, 6), (-16.6, 14), (-10, 26)), ((-15, 7), (-21, 16), (-20, 26), (-12, 32)),
                 ((-18, 7), (-24.6, 17), (-23.6, 28), (-13, 37)))),
    "c": dict(skin=(("navy",),) * 3, spar=("sky", "sky", "snow"), cut=(0.12, 0.16, 0.2),
              d=(((16, 8), (18, 15), (15.5, 28)), ((19.6, 9), (24, 18), (17, 36)),
                 ((24.4, 10), (28.8, 19), (25.4, 31), (18.8, 41.6))),
              r=(((-11, 7), (-14, 14), (-11, 28)), ((-14, 9), (-17.4, 18), (-14, 36)),
                 ((-16, 10), (-21, 19), (-19.6, 31), (-13.6, 42)))),
    "d": dict(skin=(("blue",),) * 3, spar=("navy", "navy", "snow"), cut=(0.06, 0.16, 0.22),
              d=(((17, 9), (19, 17), (15, 25)), ((22, 7), (25.4, 16), (24.6, 27.6), (18.6, 36)),
                 ((23, 6), (29, 14.6), (29.4, 28.6), (26, 41.6))),
              r=(((-10, 9), (-13, 17), (-9.6, 25)), ((-16, 7), (-22, 16), (-21, 28), (-14, 36)),
                 ((-20, 6), (-26.6, 15), (-27, 29), (-20, 42)))),
    "e": dict(skin=(("wine",),) * 3, spar=("rust",) * 3, cut=(0.12, 0.18, 0.26),
              d=(((17, 6), (19, 11), (16.5, 21)), ((22, 5), (25, 12), (22, 26)),
                 ((25.4, 9), (29, 14), (28.4, 22), (24, 31))),
              r=(((-11, 5), (-15, 11), (-12, 22)), ((-14, 5), (-20, 12), (-16, 27)),
                 ((-17, 10), (-23.6, 15), (-23, 23), (-17, 33)))),
}


def bend(a, b, hub, cut, n=5):
    """the hem between two finger tips, pulled to the hand"""
    pull = mix(mix(a, b, 0.5), hub, cut * 2)
    return [mix(mix(a, pull, t), mix(pull, b, t), t) for t in (k / n for k in range(n + 1))]


def near(d, p, e):
    """a point e px closer to the viewer"""
    return (p[0], p[1] + e, p[2]) if d.down else (p[0] - e, p[1], p[2])


def fan(d, sd, far, hand, elbow, tips, look):
    name, cut, tones = f"fan{sd}", look["cut"][LV - 1], look["skin"][LV - 1]
    if far:
        tips = [(t[0], t[1] + LV * 0.7, t[2] - LV * 1.3) for t in tips[-2:]]
    rim, hub = [(*t,) for t in tips] + [elbow], mix(hand, elbow, 0.55) if far else hand
    for k, (a, b) in enumerate(zip(rim, rim[1:])):
        hem = bend(a, b, hand, cut)
        if S == "d" and LV == 3 and k in (1, 2):
            hem[2:4] = [mix(hem[2], hand, 0.02), mix(hem[2], hand, 0.42), mix(hem[3], hand, 0.02)]
        for j, tone in enumerate(tones):
            if j and far:
                break
            edge = hem if j == 0 else [mix(hand, p, 0.62) for p in hem]
            d.poly(f"{name}p{k}{j}", [near(d, p, -0.7 + 0.2 * j) for p in [hub] + edge],
                   "flat_" + tone, name)
    spar, wide = look["spar"][LV - 1], 1.25 if S == "c" and LV == 3 else 1
    for k, e in enumerate(tips):
        bow = mix(hand, e, 0.5)
        bow = (bow[0], bow[1], bow[2] + 0.5)
        d.tube(f"{name}f{k}", [(*(mix(hub, e, 0.06) if far else hand), 0.8), (*bow, 0.9 * wide), (*e, 0.6 * wide)],
               "flat_" + (DIM.get(spar, spar) if far else spar), name, n=3)


DIM = {"purple": "wine", "snow": "sky", "sky": "blue", "rust": "wine", "orange": "wine"}


def thorns(d, name, roots, long, lean, mat, r=1.3):
    """spines on a line of roots (s, f, h): long px, lean (s, f, h) their way"""
    for k, (p, z) in enumerate(zip(roots, long)):
        q = lean[k] if isinstance(lean, list) else lean
        d.tube(f"{name}{k}", [(*p, r), (*(p[c] + q[c] * z for c in range(3)), 0.3)], mat,
               f"{name}{k}", n=1)


def elder(d, form, up, c):
    if LV == 1:
        return
    line = smooth([p[:3] for p in form["neck"]], 4)
    if d.down:
        n, z, h = ((3, 5, 24), (7, 7.4, 28.6))[LV - 2]
        xs = [(k - (n - 1) / 2) * (3.4, 2.8)[LV - 2] for k in range(n)]
        thorns(d, "mane", [(x, 1, h - abs(x) * 0.3 + up) for x in xs],
               [z - abs(x) * 0.3 for x in xs], [(x * 0.07, 0, 1) for x in xs], "flat_navy", 1.5)
    else:
        r, n, z = ((3.4, 4, 5.4), (4.2, 5, 7.6))[LV - 2]
        pick = [line[round(2 + k * 8 / (n - 1))] for k in range(n)]
        thorns(d, "mane", [(0, p[1] + c - 0.4, p[2] + r * 0.8 + up) for p in pick], [z] * n,
               (0, -0.62, 0.8), "flat_navy", 1.4 + LV * 0.15)


def ember(d, form, up, c):
    if LV == 1:
        return
    n = LV
    if d.down:
        h, w = ((25.4, 2.6), (30, 3.6))[LV - 2]
        for k in range(n - 1):
            z = h - k * 2.6
            d.tube(f"seam{k}", [(-w, 12 + k * 2, z + 2, 0.5), (0, 13 + k * 2, z + 0.6, 0.6),
                                (w, 12 + k * 2, z + 2, 0.5)], "flat_orange", "neck", n=1)


def winter(d, form, up, c, b):
    if LV == 1:
        return
    sh, el, wr, kn = form["d" if d.down else "r"]
    for sd, far in pair(d):
        m = b[0] if sd < 0 else b[1]
        q = 0 if d.down else 2.2 * sd * (0.7, 0.85, 1)[LV - 1] + c
        mat = "far_c" if far else "plate_c"
        if d.down:
            r = el[3] + (0.7, 1.1)[LV - 2]
            d.tube(f"cap{sd}", [((el[0] - 3.4) * sd, el[1] + 6, el[2] + 0.6 + m, r),
                                ((el[0] + 1.2) * sd, el[1] + 6, el[2] + 0.6 + m, r - 0.2)], mat,
                   f"cap{sd}", n=1)
        else:
            d.tube(f"cap{sd}", [((el[0] + 1) * sd, el[1] + q + 3.4 + LV * 0.5, el[2] - 1.4 + m, el[3] + LV * 0.4),
                                ((el[0] + 1) * sd, el[1] + q + 0.4, el[2] + 0.2 + m, el[3] + LV * 0.4)],
                   mat, f"cap{sd}", n=1)
    n, z, r = ((2, 3.4, 1.7), (3, 7, 2))[LV - 2]
    if d.down:
        n, h, z, r = (1, (23.4,), 3.4, 1.5) if LV == 2 else (3, (26, 28.4, 26), 6.6, 1.7)
        thorns(d, "scute", [((k - (n - 1) / 2) * 5 * (LV - 1.6), 2, h[k] + up) for k in range(n)],
               [z] * n, [((k - (n - 1) / 2) * 0.2, 0, 1) for k in range(n)], "plate_c", r)
    else:
        line = smooth(form["neck"], 6)
        thorns(d, "scute", [(0, p[1] + c - 0.6, p[2] + p[3] * 0.7 + up)
                            for p in (line[3 + round(k * 9 / (n - 1))] for k in range(n))],
               [z] * n, (0, -0.42, 0.9), "plate_c", r)


def rust(d, form, y, b):
    if LV == 3:
        d.spot("scar", *((17, 31) if d.down else (31, 28)))
    if LV > 1:
        far = form["tail"]
        d.spot("club", 32 + far[1] + 3, (42, 41)[LV - 2] - (y > 0)) if d.down else d.spot(
            "club", 32 - far[3] + (1, 3)[LV - 2], (41, 37)[LV - 2] - (y > 0))


def wyvern(d, i):
    form, look = FORM[LV], SETS[S]
    b = [0, 1, 1, 1, 0, 0, 0, 0][i], [0, 0, 0, 0, 1, 1, 1, 0][i]
    y = [0, 0, 0, 1, 1, 1, 0, 0][i]
    t = [0, 0, 1, 1, 1, 0, 0, 0][i]
    up, c = max(b), 0 if d.down else (-2, -1, -1)[LV - 1]
    plain = "hide_c2" if S == "c" and LV > 1 else f"hide_{S}"
    fat = (0.9, 1.12, 1.32)[LV - 1] if S == "e" else 1
    body, limb, dim = f"hide_{S}", f"limb_{S}", f"far_{S}"
    rise = lambda p, m: (p[0], p[1] + c, p[2] + m, p[3])
    d.tube("trunk", [(*rise(p, up if k > 1 else 0)[:3], p[3] * fat)
                     for k, p in enumerate(form["trunk"])], plain)
    ls, lf, lr, sr = form["leg"]
    for sd, far in pair(d):
        hide, m = dim if far else limb, b[0] if sd < 0 else b[1]
        q = 0 if d.down else 2.2 * sd * (0.7, 0.85, 1)[LV - 1] + c
        sh, el, wr, kn = form["d" if d.down else "r"]
        sole = d.sole(0 if d.down else kn[0] * sd, kn[1] if d.down else 0, kn[2] - 0.2)
        arm = [(sh[0] * sd, sh[1] + (0 if d.down else c), sh[2] + m, sh[3]),
               (el[0] * sd, el[1] + q, el[2] + m, el[3]), (wr[0] * sd, wr[1] + q, wr[2], wr[3]),
               (kn[0] * sd, kn[1] + q, sole, kn[2])]
        arm = [(*p[:3], p[3] * fat) for p in arm]
        d.tube(f"arm{sd}", arm, hide, f"arm{sd}")
        if d.down:
            d.spot(f"paw{(sd + 1) // 2}", 32 + round(kn[0]) * sd, 46)
        else:
            d.spot(f"paw{(sd + 1) // 2}", 32, 46)
            claws(d, f"knuckle{sd}", kn[0] * sd, kn[1] + q + 1, 1, f"claw_{S}", 3, form["claw"])
        fs, ff = (ls if d.down else ls * 0.7) * sd, lf + (0 if d.down else c + 1.6 * sd + LV * 0.6)
        hip = form["trunk"][0]
        d.tube(f"leg{sd}", [(3 * sd, hip[1] + 3 + c, hip[2] + 1, lr), (fs + 0.8 * sd, ff + 3,
                                                                    hip[2] * 0.66, lr * 0.75),
                            (fs, ff, d.sole(fs, ff, sr), sr)], dim if d.down else hide,
               f"leg{sd}")
        hand = (wr[0] * sd + 0.4 * sd, wr[1] - 1 + q, wr[2] * 0.8)
        if d.down:
            tips = [(s * sd, -9, h - 2.2 + 0.8 * t) for s, h in look["d"][LV - 1]]
        else:
            tips = [(wr[0] * sd, f + q, h - 1 + 0.8 * t) for f, h in look["r"][LV - 1]]
        fan(d, sd, far, hand, (el[0] * sd, el[1] - 2 + q, el[2]), tips, look)
    far1, far2, back, end = form["tail"]
    if d.down:
        d.tube("neck", [rise(p, up if k == 0 else 0) for k, p in enumerate(form["front"])], limb,
               "neck")
        d.tube("tail", [(1, hip[1] + 2, hip[2], lr), (4, -13, 5, lr * 0.9), (far1 * 0.66, -14, 2, lr * 0.7), (far1, -9, 0.6, 1.4),
                        (far2, -7, 0.7, 1.1), (far2 + 4, -7, 1.4 + y * 0.6, 0.3)], dim)
    else:
        d.tube("neck", [rise(p, up * (1, 1, 0, 0)[k]) for k, p in enumerate(form["neck"])], plain)
        d.tube("tail", [(0, hip[1] + 1 + c, hip[2], lr), (0, -back + c, hip[2] * 0.6, lr * 0.75),
                        (0, -(back + end) / 2 + c, 4, 1.2), (0, -end + c, 5 + y * 0.6, 0.3)] if S != "e" else
               [(0, hip[1] + 1 + c, hip[2], lr * fat), (0, -back + c, hip[2] * 0.5, lr * 0.9),
                (0, -(back + end) / 2 + c, hip[2] * 0.4, lr * 0.64),
                (0, -end + (0, 2, 4)[LV - 1] + c, (4, 6, 9)[LV - 1], (0.5, 1.2, 1.4)[LV - 1])], body)
    if S == "a":
        elder(d, form, up, c)
    elif S == "b":
        ember(d, form, up, c)
    elif S == "c":
        winter(d, form, up, c, b)
    elif S == "e":
        rust(d, form, y, b)
    hx, hy, rx, ry = form["head"]
    d.spot("head", hx, hy + y) if d.down else d.spot("head", rx, ry + y)


for facing in ("down", "right"):
    for i in range(FRAMES):
        wyvern(Draw(facing, i), i)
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
