# the dragon's body sets f coil, g mantler, h warden, i carrion, j pickaxe; LV 1 2 3. posed frame by
# frame in cell px: x, y as on the screen, near = px toward the viewer. tubes are round limbs,
# polys flat skins, rows drawn px (a letter a colour: scratch/bodies/glyph.py). units art px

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
        PARTS.append((name, "root", shape, (1, 1, 1), (0, 0, 0), (0, 0, 0), "set_dragon_fj_" + mat,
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

    def patch(self, x, y):
        """ink far behind a px where two parts leave a pinhole (holes.txt, from align.py)"""
        self.n = 900 + x * 50 + y
        self.rows(x, y, ["k"], -24)

    def spike(self, base, tip, wide, color, near, bend=0.0):
        """a claw or a thorn: a wedge from base to tip, its middle bent sideways"""
        dx, dy = tip[0] - base[0], tip[1] - base[1]
        n = math.hypot(dx, dy) or 1
        px, py = -dy / n, dx / n
        mx, my = base[0] + dx * 0.55 + px * bend, base[1] + dy * 0.55 + py * bend
        w, m = wide / 2, wide * 0.36
        self.poly([(base[0] + px * w, base[1] + py * w), (mx + px * m, my + py * m), tuple(tip),
                   (mx - px * m, my - py * m), (base[0] - px * w, base[1] - py * w)], color, near)

    def skin(self, wrist, tips, colors, near, cut):
        """a wing's panels: from the wrist to each pair of finger ends, the hem cut in by cut"""
        for k, (a, b) in enumerate(zip(tips, tips[1:])):
            c = cut[k] if isinstance(cut, (list, tuple)) else cut
            mid = mix(mix(a, b, 0.5), wrist, c)
            hem = [mix(mix(a, mid, t), mix(mid, b, t), t) for t in (0.2, 0.4, 0.6, 0.8)]
            self.poly([wrist, a] + hem + [b], colors[k % len(colors)], near - k * 0.1, "skin")

    def bones(self, wrist, tips, color, near, wide=1.6, past=0.0):
        for t in tips:
            n = math.hypot(t[0] - wrist[0], t[1] - wrist[1])
            self.spike(wrist, mix(wrist, t, 1 + past / n), wide, color, near)


def two(d, fn):
    for s in (-1, 1):
        fn(s, lambda *ps, s=s: [(CX + s * p[0], *p[1:]) for p in ps])


HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "scratch",
                    "bodies", "dragon_fj")
exec(compile(open(os.path.join(HERE, f"set_{S}.py")).read(), S, "exec"))

HOLES = [line.split() for line in open(os.path.join(HERE, "holes.txt"))]
for facing in ("down", "right"):
    for i in range(FRAMES):
        for who, where, frame, x, y in HOLES:
            if (who, where, frame) == (f"{S}{LV}", facing, str(i)):
                Draw(f"{facing}", i).patch(int(x), int(y))
        (right if facing == "right" else down)(Draw(facing, i), i)

ACTIONS = {f: [(start + k * TICK, {"root": ("loc", 0, 0, 0)}) for k in range(FRAMES + 1)]
           for f, start in (("down", 0), ("right", 200))}


def shown(facing):
    return [[n for n, when in ONLY.items() if when != (facing, i)] + [""] for i in range(FRAMES)]


SHOTS = [(f"idle_{f}", f, f, [ACTIONS[f][i][0] for i in range(FRAMES)], shown(f))
         for f in ("down", "right")]
