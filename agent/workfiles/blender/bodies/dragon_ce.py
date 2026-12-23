# two dragons, SET c hooded wyvern, e antler; LV 1 2 3. posed frame by frame in cell px: x, y as on
# the screen, near = px toward the viewer. tubes are round limbs, polys flat skins, rows drawn px
# (a letter a colour: scratch/bodies/glyph.py). units art px. drawn by dragon_ce/go.sh

import math
import os

import bmesh

S = os.environ.get("SET", "f")
LV = int(os.environ.get("LV", "1"))
CELL, GROUND, TILT = (64, 48), (32.0, 47.0), 0.25
TICK, FRAMES, CX = 10, 8, 32.0
BONES, PARTS, WELD, ONLY = [("root", None, (0, 0, 0), (0, 0, 2))], [], {}, {}


def sub(a, b):
    return tuple(p - q for p, q in zip(a, b))


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def unit(a):
    n = math.sqrt(sum(c * c for c in a)) or 1
    return tuple(c / n for c in a)


def mix(a, b, t):
    return tuple(p + (q - p) * t for p, q in zip(a, b))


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
        self.facing, self.i, self.n = facing, i, 0

    def at(self, p):
        x, y, near = p[0] - GROUND[0], p[1], p[2] if len(p) > 2 else 0
        z = GROUND[1] - y + near * TILT
        return (x, -near, z) if self.facing == "down" else (-near, -x, z)

    def put(self, shape, mat, weld, shade=None):
        self.n += 1
        name = f"{mat}{self.n}@{self.facing}{self.i}"
        ONLY[name] = (self.facing, self.i)
        PARTS.append((name, "root", shape, (1, 1, 1), (0, 0, 0), (0, 0, 0), "set_dragon_ce_" + mat,
                      self.at(shade) if shade else None))
        if weld:
            WELD[name] = weld

    def tube(self, pts, mat, weld=None, n=4, shade=None):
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
        self.put(shape, mat, weld, shade)

    def poly(self, pts, color, near=0, weld=None):
        """a flat sheet turned to the viewer"""
        area = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(pts, pts[1:] + pts[:1]))
        pts = pts if area < 0 else pts[::-1]
        ps = [self.at((p[0], p[1], near)) for p in pts]
        self.put(lambda bm: bm.faces.new([bm.verts.new(p) for p in ps]), "flat_" + color, weld)

    def rows(self, x, y, rows, near, flip=False):
        """drawn px, upper left at cell px x, y; flip: laid mirrored over the middle too"""
        x, y = round(x), round(y)
        for color in sorted(set("".join(rows)) - {"."}):
            cells = [(x + c, y + r) for r, row in enumerate(rows) for c, v in enumerate(row)
                     if v == color]
            cells += [(63 - c, r) for c, r in cells] if flip else []
            quads = [[self.at((a + p, b + q, near)) for p, q in ((0, 0), (0, 1), (1, 1), (1, 0))]
                     for a, b in cells]

            def shape(bm, quads=quads):
                for quad in quads:
                    bm.faces.new([bm.verts.new(p) for p in quad])
            self.put(shape, "px_" + color, "drawn")

    def spike(self, base, tip, wide, color, near, bend=0.0, weld=None):
        """a claw or a thorn: a wedge from base to tip, its middle bent sideways"""
        dx, dy = tip[0] - base[0], tip[1] - base[1]
        n = math.hypot(dx, dy) or 1
        px, py = -dy / n, dx / n
        mx, my = base[0] + dx * 0.55 + px * bend, base[1] + dy * 0.55 + py * bend
        w, m = wide / 2, wide * 0.36
        self.poly([(base[0] + px * w, base[1] + py * w), (mx + px * m, my + py * m), tuple(tip),
                   (mx - px * m, my - py * m), (base[0] - px * w, base[1] - py * w)], color, near,
                   weld)

    def skin(self, wrist, tips, colors, near, cut):
        """a wing's panels: from the wrist to each pair of finger ends, the hem cut in by cut"""
        for k, (a, b) in enumerate(zip(tips, tips[1:])):
            c = cut[k % len(cut)] if isinstance(cut, (list, tuple)) else cut
            mid = mix(mix(a, b, 0.5), wrist, c)
            hem = [mix(mix(a, mid, t), mix(mid, b, t), t) for t in (0.2, 0.4, 0.6, 0.8)]
            self.poly([wrist, a] + hem + [b], colors[k % len(colors)], near - k * 0.1, "skin")

    def bones(self, wrist, tips, color, near, wide=1.6, past=0.0):
        for t in tips:
            n = math.hypot(t[0] - wrist[0], t[1] - wrist[1])
            self.spike(wrist, mix(wrist, t, 1 + past / n), wide, color, near, 0, "skin")


def two(d, fn):
    for s in (-1, 1):
        fn(s, lambda *ps, s=s: [(CX + s * p[0], *p[1:]) for p in ps])


UP = [0, 0, 1, 1, 1, 1, 0, 0]
HD = [0, 0, 0, 1, 1, 1, 1, 0]
LATE = [0, 0, 0, 0, 1, 1, 1, 0]

HOOD_HEAD_D = [
    "kk......kk", "kuk.kk.kwk", "kuukuukwwk", "kuuuouwwwk", ".kuuouwwk.", ".kkuouwkk.",
    ".kskuwksk.",
    ".kkkuwkkk.", "..kuuwwk..", "..kuuwwk..", "..kuuwwk..", "..kuuwwk..", ".kuuuwwwk.",
    ".kukuwkwk.",
    ".kWwwwwWk.", "..kWkkWk..", "...k..k..."]
HOOD_HEAD_R = [
    "kkk............", "kuukkkk........", ".kuuoookkk.....", "..kuuuuookkk...", "..kukkkuuuoukk.",
    "..kwuskkuuuuuuk", "..kwwuuuuuuukuk", "..kwwkkkkkkkkkk", "..kwwwWwwwwWk..", "...kkwwwwwkk...",
    ".....kkkkk....."]


def fan(d, m, root, ends, near, skins, cut, bare, wide=1.5, bone="s"):
    """skin on spines: roots along the neck, ends of the spines, bare px past the skin"""
    for k in range(len(ends) - 1):
        a, b, p, q = ends[k], ends[k + 1], root[k], root[k + 1]
        a, b = mix(p, a, 1 - bare / math.dist(p, a)), mix(q, b, 1 - bare / math.dist(q, b))
        pull = mix(mix(a, b, 0.5), mix(p, q, 0.5), cut)
        hem = [mix(mix(a, pull, t), mix(pull, b, t), t) for t in (0.2, 0.4, 0.6, 0.8)]
        d.poly(m(p, a, *hem, b, q), skins[k % len(skins)], near, "hood")
    for p, a in zip(root, ends):
        d.spike(*m(p, a), wide + 0.8, bone, near + 0.4, 0, "hood")


def blade(d, m, arm, tips, inner, near, skins, bone, cut, past, claw, hand=None):
    """a folded wing: arm to the wrist, long fingers to the ground, skin between them"""
    wrist = arm[-1][:2]
    d.skin(m(wrist)[0], m(*tips, inner), skins, near, cut)
    if hand:
        w = m(wrist)[0]
        for q in m(*tips):
            q = mix(w, q, 1 + past / math.dist(w, q))
            n = math.dist(w, q)
            px, py = (w[1] - q[1]) / n * 0.62, (q[0] - w[0]) / n * 0.62
            d.poly([(w[0] + px, w[1] + py), (q[0] + px, q[1] + py), (q[0] - px, q[1] - py),
                    (w[0] - px, w[1] - py)], hand, near + 0.6, "skin")
    else:
        d.bones(m(wrist)[0], m(*tips), bone, near + 0.6, 1.5, past)
    d.tube(m(*[(x, y, (near + 2) * min(k, 1), r) for k, (x, y, r) in enumerate(arm)]), bone, "arm")
    d.spike(*m((wrist[0], wrist[1]), claw), 2.8, "s", near + 5)


def hood_down(d, i):
    u, h, t = UP[i], HD[i], LATE[i]
    d.tube([(36, 33, 0, 2), (39, 39, -9, 2), (42, 43.4, -9, 1.6), (46.6, 44.4 - t, -9, 0.4)], "w",
           "tail")
    d.tube([(32, 26 - u, 0, 4.4), (32, 30 - u, 0, 5), (32, 34.6, 0, 3.4)], "u", "trunk")
    grow, bare, cut = ((0, 0.6, 0.06), (2, 3, 0.14), (4, 4.2, 0.2))[LV - 1]
    ends = [[(4.6, 6.2), (11, 7.8), (14.4, 14), (11.4, 21), (7.6, 27)],
            [(6, 4.6), (14.8, 5.8), (18.6, 12.6), (13, 20.4), (8.4, 27)],
            [(7.4, 3), (18.4, 4), (21.8, 10.6), (13.4, 19.6), (9, 27)]][LV - 1]
    root = [(1, 13), (1.4, 15), (1.6, 18), (1.6, 23), (1.6, 28)]
    ends = [(x + t * 0.8 * (k < 4), y - h) for k, (x, y) in enumerate(ends)]
    root = [(x, y - h) for x, y in root]
    tips = [(20.8 + LV * 0.5, 46), (16.4 + LV * 0.3, 43.4 + LV * 0.6), (12, 37 + LV)]

    def one(s, m):
        blade(d, m, [(5, 28 - u, 1.6), (11, 24 - u, 1.6), (15.6, 20.6 - u, 1.5)], tips, (8, 29),
              -12, ["w"], "u", ((0.08, 0.1, 0.3), (0.28, 0.3, 0.42), (0.34, 0.36, 0.46))[LV - 1],
              0.0, (19 + LV * 0.4, 18.4 - LV * 0.6 - u), "u")
        fan(d, m, root, ends, 4, ["o"], cut, bare)
        d.tube(m((3.2, 32, 1, 3.2), (7.6, 36.6, 6, 2.8), (6.4, 41.4, 3, 1.5), (6.8, 45, 5, 1.5)),
                "u",
               f"leg{s}")
        d.rows(CX + s * 6.8 - 3, 44, ["kuuuuk", "sskssk", "kkkkkk"], 9)
    two(d, one)
    d.tube([(32, 30 - u, 6, 4), (32, 24 - h, 7, 3), (32, 16 - h, 7, 2.6)], "u", "neck")
    d.rows(27, 9 - h, HOOD_HEAD_D, 14)


def hood_right(d, i):
    u, h, t = UP[i], HD[i], LATE[i]
    same = lambda *ps: list(ps)
    d.tube([(26, 32, 0, 3.6), (18, 33.4, -2, 2.6), (13, 32.6, -2, 1.7), (9.4, 29.6 - t, -2, 1),
            (7.4, 24 - t, -2, 0.1)], "u",
           "tail")
    d.tube([(32, 31, 0, 3), (39, 36.6, -8, 2.4), (35, 41, -8, 1.6), (37, 45, -8, 1.5)], "w",
            "farleg")
    d.rows(35, 44, ["kwwwwk", "sskssk", "kkkkkk"], -4)
    d.tube([(26, 32, 0, 4), (31, 30 - u, 0, 5.4), (36, 27 - u, 0, 5), (38, 24 - u, 0, 3.6)], "u",
           "trunk")
    d.tube([(37, 26 - u, 1, 4), (40, 21 - h, 1, 3), (39, 16 - h, 1, 2.8), (41, 13 - h, 1, 2.8)],
            "u",
           "neck")
    grow, bare, cut = ((-1.4, 0.6, 0.06), (2, 3.4, 0.16), (6, 4.4, 0.22))[LV - 1]
    ends = [[(33.6, 6.2), (27.6, 8.4), (25, 14.6), (26.6, 21.4), (31.4, 27)],
            [(32, 4.6), (24.4, 6.6), (21.6, 13.6), (23.6, 20.6), (30, 27)],
            [(31, 3), (20.6, 4), (16.4, 11), (20.6, 18.6), (28.6, 27)]][LV - 1]
    root = [(40, 12), (39.4, 14.6), (38.6, 17.6), (38.6, 21), (37, 25)]
    ends = [(x - t * 0.8 * (k < 4), y - h) for k, (x, y) in enumerate(ends)]
    root = [(x, y - h) for x, y in root]
    fan(d, same, root, ends, 12, ["o"], cut, bare)
    far = [(43.6, 16), (48 + grow * 0.3, 18), (49 + grow * 0.4, 23), (46 + grow * 0.3, 27.6),
            (40, 29)]
    fan(d, same, [(40, 15 - h), (40, 18 - h), (40, 21 - h), (39, 24 - h), (38, 27 - h)],
        [(x, y - h) for x, y in far], -2, ["o"], cut * 0.8, (0.4, 1.6, 2.4)[LV - 1])
    d.tube([(29.6, 31, 1, 4), (34, 36.8, 7, 3), (28.4, 41.4, 7, 1.7), (30, 45, 7, 1.6)], "u", "leg")
    d.rows(28, 44, ["kuuuuk", "sskssk", "kkkkkk"], 9)
    blade(d, same, [(32, 28 - u, 2.4), (26, 27 - u, 2), (18.6, 21.6 - u, 1.6)],
          [(11.6 - LV, 46), (16.4 - LV * 0.5, 44.4 + LV * 0.4), (22, 36.6 + LV * 2)], (28, 30), 14,
          ["w"],
          "u", ((0.06, 0.08, 0.2), (0.24, 0.26, 0.36), (0.42, 0.42, 0.44))[LV - 1], 0.0,
          (17 - LV * 0.4, 18 - LV * 0.6 - u), "u")
    d.rows(39, 6 - h, HOOD_HEAD_R, 16)



def bones2(strokes):
    """thin branches as px: 2 wide, the last px of a branch pale; light from the upper left"""
    solid, tips = set(), set()
    for line in strokes:
        for a, b in zip(line, line[1:]):
            n = max(abs(b[0] - a[0]), abs(b[1] - a[1]), 1)
            for k in range(n + 1):
                x, y = round(a[0] + (b[0] - a[0]) * k / n), round(a[1] + (b[1] - a[1]) * k / n)
                solid |= {(x, y), (x + 1, y), (x, y + 1), (x + 1, y + 1)}
        x, y = line[-1]
        tips |= {(x, y), (x + 1, y), (x, y + 1)}
    return solid, tips


def antler(d, strokes, near, h, ramp="Wsu", both=False):
    solid, tips = bones2(strokes)
    if both:
        solid |= {(63 - x, y) for x, y in solid}
        tips |= {(63 - x, y) for x, y in tips}
    lit = {}
    for x, y in solid:
        low = (x, y + 1) not in solid or (x + 1, y) not in solid
        shade = 2 if low and (x - 1, y - 1) in solid else 1
        lit[x, y] = ramp[0 if (x, y) in tips else shade]
    x0, y0 = min(x for x, _ in lit), min(y for _, y in lit)
    x1, y1 = max(x for x, _ in lit), max(y for _, y in lit)
    d.rows(x0, y0 - h, ["".join(lit.get((x, y), ".") for x in range(x0, x1 + 1))
                        for y in range(y0, y1 + 1)], near)


# the left antler facing down, cell px; facing right the near one and the far one
RACK_D = {1: [[(28, 14), (25, 10), (20, 9), (16, 5)], [(24, 10), (24, 7), (25, 4)]],
          2: [[(28, 14), (25, 11), (19, 11), (14, 8), (12, 3)], [(24, 11), (23, 8), (25, 4)],
              [(18, 10), (17, 7), (18, 3)]],
          3: [[(28, 14), (25, 12), (18, 12), (12, 9), (9, 3)], [(24, 11), (23, 8), (25, 3)],
              [(18, 11), (17, 7), (19, 3)], [(13, 10), (13, 7), (14, 3)], [(13, 11), (9, 12)]]}
RACK_R = {1: [[(43, 13), (39, 10), (33, 9), (28, 5)], [(38, 9), (37, 7), (39, 4)]],
          2: [[(43, 13), (39, 11), (32, 10), (27, 8), (24, 3)], [(38, 10), (37, 7), (39, 3)],
              [(32, 9), (30, 6), (32, 3)]],
          3: [[(43, 13), (39, 11), (32, 11), (25, 9), (20, 3)], [(38, 10), (37, 7), (39, 3)],
              [(32, 10), (30, 6), (33, 3)], [(26, 9), (25, 6), (26, 3)], [(26, 10), (20, 11)]]}
FAR_R = {1: [[(46, 13), (48, 9), (46, 5)]], 2: [[(46, 13), (49, 9), (46, 3)]],
         3: [[(46, 13), (49, 9), (45, 3)], [(49, 9), (51, 5)]]}
ANT_HEAD_D = [
    "...kkkkkk...", "..kwukkuwk..", ".kwuwoowwwk.", "kuuwwuuwwwwk", "kwkkwuuwkkwk", ".kkkkuukkkk.",
    ".kkskuukskk.", ".kwkkuukkwk.", "..kwkuukwk..", "...kwuuwk...", "...kwuuwk...", "..kWwuuwWk..",
    "..kkwuuwkk..", "..kwwoowwk..", "..kwkuukwk..", "..kwwuwwwk..", "..kWkwwkWk..", "..kWkkkkWk..",
    "...k....k..."]
ANT_HEAD_R = [
    "...kkkkk.........", "..kwuuuukkk......", ".kwwwwuuuuukkkk..", ".kwkkkwwwwuuuukkk",
    "kwwwwskkwwwwwuuuk", "kwwwwwwwwwwwwwkwk", "sswwwwkWkkWkkWkk.", "ksswwwwkkkkkkkk..",
    ".kkkwwwwwwwwwk...", "....kkkkkkkkk...."]


# the mane facing down: its left half from x 22, y 22; the right half is its mirror, shaded
MANE = {1: [".....uuuuu", "....uuuuuu", "...uuuuuuu", "....uuuuuu", "....uuuuuu", "...uuuuuuu",
        "...uukuuuu",
            "....uuuuuu", "....uuuuuu", "....uukuuu", ".....uuuuu", ".....uukuu", ".....uu.uu",
            ".......uu."],
        2: [".....uuuuu", "....uuuuuu", "...uuuuuuu", "..uuuuuuuu", "..uukuuuuu", "...uuuuuuu",
                "..uuuuuuuu",
            "..uuukuuuu", "..uu.uuuuu", "....uuuuuu", "...uuuukuu", "...uuukuuu", "...uu.uuuu",
            ".....uuk.u",
            ".....uu..."],
        3: [".....uuuuu", "....uuuuuu", "...uuuuuuu", "..uuuuuuuu", ".uuukuuuuu", ".uukuuuuuu",
                "...uuuuuuu",
            "..uuuuuuuu", ".uuuukuuuu", ".uuukuuuuu", ".uu.uuuuuu", "...uuuukuu", "..uuuukuuu",
            "..uuukuuuu",
            "..uu.uukuu", ".....uuk.u", "....uuu...", "....uu...."]}


def mane(half):
    """both halves, an ink ring round them, the right edges a tone darker"""
    grid = {(x, y): c for y, row in enumerate(half) for x,
            c in enumerate(row + row[::-1]) if c != "."}
    for (x, y), c in list(grid.items()):
        if c == "u" and x > 9 and grid.get((x + 1, y), "k") == "k":
            grid[x, y] = "w"
    for y, row in enumerate(ANT_HEAD_D[8:]):
        for x, c in enumerate(row):
            for q in ((x + 3, y), (x + 5, y), (x + 4, y + 1)) if c != "." else ():
                if q in grid:
                    grid[q] = "k"
    for x, y in list(grid):
        for q in ((x + 1, y), (x - 1, y), (x, y + 1)):
            grid.setdefault(q, "k")
    return ["".join(grid.get((x, y), ".") for x in range(20)) for y in range(len(half) + 1)]


def locks(d, m, pairs, color, near, wide=3.4):
    for a, b in pairs:
        d.spike(*m(a, b), wide, color, near, 0.6)


def antler_down(d, i):
    u, h, t = UP[i], HD[i], LATE[i]
    d.tube([(32, 31, 0, 3), (44, 39, -14, 2), (50, 41.6, -14, 1.5), (53, 40.4 - t, -14, 1),
            (54, 37 - t, -14, 0.5)], "w",
           "tail")
    d.tube([(32, 26 - u, 0, 4.2), (32, 32 - u, 0, 5), (32, 36, 0, 3.4)], "w", "trunk")

    def one(s, m):
        d.tube(m((3, 33, 0, 2), (7.6, 40, -8, 1.6), (8, 45, -8, 1.5)), "k", f"hind{s}")
        d.tube(m((3.6, 31 - u, 1, 2.6), (5.4, 38, 5, 1.9), (5, 45, 5, 1.6)), "w", f"leg{s}")
        d.rows(CX + s * 5 - 3, 44, ["kwwwwk", "sskssk", "kkkkkk"], 9)
        blade(d, m, [(3, 26 - u, 2.4), (9, 22.6 - u, 2), (15, 20 - u, 1.6)],
              [(20.6 + LV * 0.5, 44 + LV * 0.6), (16.4 + LV * 0.2, 45.8), (11.4, 42 + LV)],
              (8, 33), 2,
              ["k"], "w", ((0.1, 0.1, 0.18), (0.24, 0.24, 0.32), (0.5, 0.5, 0.5))[LV - 1], 0.0,
              (16.8, 15.6 - u), "u")
    d.tube([(32, 31 - u, 7, 3.6), (32, 26 - h, 9, 3.4), (32, 18 - h, 9, 3)], "u", "neck")
    two(d, one)
    antler(d, RACK_D[LV], 13, h, both=True)
    d.rows(22, 22 - h, mane(MANE[LV]), 13)
    d.rows(26, 14 - h, ANT_HEAD_D, 16)


def antler_right(d, i):
    u, h, t = UP[i], HD[i], LATE[i]
    same = lambda *ps: list(ps)
    long = (0, 2, 4)[LV - 1]
    d.tube([(17, 31, 0, 2.6), (13, 37, -2, 1.9), (11, 42.6, -2, 1.4), (9.4, 43.4 - t, -2, 0.5)],
            "w", "tail")
    d.tube([(34, 29 - u, 0, 2.6), (39.6, 37, -6, 1.8), (38.6, 45, -6, 1.5)], "k", "farleg")
    d.rows(37, 44, ["kwwwwk", "sskssk", "kkkkkk"], -4)
    d.tube([(21, 30, 0, 2.6), (25, 37, -6, 2), (23.6, 45, -6, 1.5)], "k", "farhind")
    d.tube([(18, 31, 0, 3), (25, 30, 0, 3.6), (32, 28 - u, 0, 4.8), (36, 26 - u, 0, 4)], "w",
            "trunk")
    d.tube([(19, 30, 1, 3.2), (20.6, 36.6, 6, 2.4), (16.6, 41, 6, 1.6), (17.4, 45, 6, 1.5)], "w",
            "hind")
    d.rows(15, 44, ["kwwwwk", "sskssk", "kkkkkk"], 9)
    d.tube([(33, 29 - u, 1, 3), (34, 37, 7, 2), (32.6, 45, 7, 1.6)], "w", "fore")
    d.rows(31, 44, ["kwwwwk", "sskssk", "kkkkkk"], 9)
    d.tube([(34, 26 - u, 1, 3.8), (38.6, 25 - u, 4, 3), (41.6, 21 - h, 4, 2.6),
            (43, 17 - h, 4, 2.6)], "w",
           "neck")
    locks(d, same, [((36, 25 - h), (35, 34 + long - h)), ((38.4, 24 - h), (37.6, 32.8 + long - h)),
                    ((41.2, 22 - h), (40.6, 30.4 + long * 0.7 - h)),
                    ((41, 16 - h), (35, 15.6 - long * 0.4 - h)), ((39, 19 - h),
                    (33, 19 - long * 0.4 - h)),
                    ((37, 22 - h), (31, 22 - long * 0.4 - h))], "u", 11, 3.6)
    blade(d, same, [(34, 27 - u, 2.4), (30, 22 - u, 2), (24.6, 18.6 - u, 1.6)],
          [(11.6 - LV * 0.4, 36 + LV * 1.2), (15.4 - LV * 0.2, 41.6 + LV * 0.8),
          (20.6, 43 + LV * 0.8), (27, 39 + LV)],
          (31, 32), 14, ["k"], "w", ((0.08, 0.1, 0.1), (0.24, 0.24, 0.28),
          (0.46, 0.48, 0.5))[LV - 1],
          0.0, (22.8, 14 - u), "u")
    antler(d, FAR_R[LV], 2, h, "uww")
    antler(d, RACK_R[LV], 18, h)
    d.rows(39, 13 - h, ANT_HEAD_R, 17)

DRAW = {"c": (hood_down, hood_right), "e": (antler_down, antler_right)}[S]
for i in range(FRAMES):
    DRAW[0](Draw("down", i), i)
    DRAW[1](Draw("right", i), i)

ACTIONS = {f: [(start + k * TICK, {"root": ("loc", 0, 0, 0)}) for k in range(FRAMES + 1)]
           for f, start in (("down", 0), ("right", 200))}


def shown(facing):
    return [[n for n, when in ONLY.items() if when != (facing, i)] + [""] for i in range(FRAMES)]


SHOTS = [(f"idle_{f}", f, f, [ACTIONS[f][i][0] for i in range(FRAMES)], shown(f))
         for f in ("down", "right")]
